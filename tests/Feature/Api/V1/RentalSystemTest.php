<?php

namespace Tests\Feature\Api\V1;

use App\Models\RentalItem;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RentalSystemTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_rental_booking_calculates_cost_and_prevents_double_booking(): void
    {
        $customer = User::create([
            'role_id' => Role::where('name', Role::CUSTOMER)->firstOrFail()->id,
            'name' => 'Renter',
            'email' => 'renter@scaleverse.test',
            'password' => 'Password123!',
            'is_active' => true,
        ]);
        $admin = User::create([
            'role_id' => Role::where('name', Role::ADMIN)->firstOrFail()->id,
            'name' => 'Admin',
            'email' => 'rental-admin@scaleverse.test',
            'password' => 'Password123!',
            'is_active' => true,
        ]);

        $item = RentalItem::where('slug', 'rental-itachi-1-4-museum-statue')->firstOrFail(); // 2 units
        $start = now()->addDays(2)->toDateString();
        $end = now()->addDays(4)->toDateString(); // 3 days

        $this->getJson("/api/v1/rentals/{$item->slug}/availability?start_date={$start}&end_date={$end}&quantity=2")
            ->assertOk()
            ->assertJsonPath('data.is_available', true)
            ->assertJsonPath('data.pricing.duration_days', 3);

        // Book all 2 units for start..end
        $booking = $this->actingAs($customer, 'sanctum')->postJson('/api/v1/rental-bookings', [
            'rental_item_id' => $item->id,
            'quantity' => 2,
            'start_date' => $start,
            'end_date' => $end,
            'customer_name' => 'Renter Studio',
            'customer_phone' => '08123456789',
            'shipping_address' => 'Jl. Studio No. 10',
        ])->assertCreated()
            ->assertJsonPath('data.status', 'pending')
            ->assertJsonPath('data.duration_days', 3);

        $expectedCost = (3 * (float) $item->daily_rate * 2) + ((float) $item->deposit_amount * 2);
        $this->assertEquals($expectedCost, $booking->json('data.total_cost'));

        // Overlapping date must be blocked (double booking prevention)
        $overlapStart = now()->addDays(3)->toDateString();
        $overlapEnd = now()->addDays(5)->toDateString();
        $this->actingAs($customer, 'sanctum')->postJson('/api/v1/rental-bookings', [
            'rental_item_id' => $item->id,
            'quantity' => 1,
            'start_date' => $overlapStart,
            'end_date' => $overlapEnd,
            'customer_name' => 'Renter Studio',
            'customer_phone' => '08123456789',
            'shipping_address' => 'Jl. Studio No. 10',
        ])->assertUnprocessable();

        // Non-overlapping future date succeeds
        $nextStart = now()->addDays(10)->toDateString();
        $nextEnd = now()->addDays(11)->toDateString();
        $this->actingAs($customer, 'sanctum')->postJson('/api/v1/rental-bookings', [
            'rental_item_id' => $item->id,
            'quantity' => 1,
            'start_date' => $nextStart,
            'end_date' => $nextEnd,
            'customer_name' => 'Renter Studio',
            'customer_phone' => '08123456789',
            'shipping_address' => 'Jl. Studio No. 10',
        ])->assertCreated();

        // Admin confirms and marks returned
        $bookingId = $booking->json('data.id');
        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/rental-bookings/{$bookingId}/status", ['status' => 'confirmed'])
            ->assertOk()
            ->assertJsonPath('data.status', 'confirmed');

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/rental-bookings/{$bookingId}/status", ['status' => 'returned'])
            ->assertOk()
            ->assertJsonPath('data.status', 'returned');
    }
}
