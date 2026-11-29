<?php

namespace Tests\Feature\Api\V1;

use App\Models\Product;
use App\Models\RentalItem;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class QrisPaymentTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_qris_config_and_order_rental_payment_confirmation_flow(): void
    {
        $this->getJson('/api/v1/payment/qris')
            ->assertOk()
            ->assertJsonPath('data.merchant_name', 'NSF TOURNAMENT, GAMING')
            ->assertJsonPath('data.nmid', 'ID1025434891731')
            ->assertJsonPath('data.image_url', '/images/scaleverse/qris_merchant.jpg');

        $customer = $this->makeUser(Role::CUSTOMER, 'qris-cust@scaleverse.test');
        $other = $this->makeUser(Role::CUSTOMER, 'qris-other@scaleverse.test');
        $admin = $this->makeUser(Role::ADMIN, 'qris-admin@scaleverse.test');

        $product = Product::firstOrFail();
        $this->actingAs($customer, 'sanctum');

        $this->postJson('/api/v1/cart/items', ['product_id' => $product->id, 'quantity' => 1])->assertCreated();

        $order = $this->postJson('/api/v1/checkout', [
            'customer_name' => 'QRIS Collector',
            'customer_email' => 'qris-cust@scaleverse.test',
            'customer_phone' => '081234567890',
            'shipping_address' => 'Jl. Shibuya No. 1',
            'shipping_city' => 'Jakarta',
            'shipping_province' => 'DKI Jakarta',
            'shipping_postal_code' => '12345',
            'payment_method' => 'qris',
        ])->assertCreated()
            ->assertJsonPath('data.payment_method', 'qris');

        $orderId = $order->json('data.id');

        // Other customer cannot confirm
        $this->actingAs($other, 'sanctum')
            ->postJson("/api/v1/orders/{$orderId}/confirm-payment", ['payment_reference' => 'HACK'])
            ->assertForbidden();

        // Owner customer confirms QRIS payment
        $this->actingAs($customer, 'sanctum')
            ->postJson("/api/v1/orders/{$orderId}/confirm-payment", ['payment_reference' => 'GOPAY-REF-991'])
            ->assertOk()
            ->assertJsonPath('data.payment_status', 'awaiting_verification')
            ->assertJsonPath('data.payment_reference', 'GOPAY-REF-991');

        // Rental booking QRIS payment confirm + Admin verifies paid
        $rental = RentalItem::firstOrFail();
        $booking = $this->actingAs($customer, 'sanctum')->postJson('/api/v1/rental-bookings', [
            'rental_item_id' => $rental->id,
            'quantity' => 1,
            'start_date' => now()->addDays(2)->toDateString(),
            'end_date' => now()->addDays(3)->toDateString(),
            'customer_name' => 'QRIS Renter',
            'customer_phone' => '08123456789',
            'shipping_address' => 'Jl. Studio',
        ])->assertCreated();

        $bookingId = $booking->json('data.id');
        $this->actingAs($customer, 'sanctum')
            ->postJson("/api/v1/rental-bookings/{$bookingId}/confirm-payment", ['payment_reference' => 'BCA-QRIS-77'])
            ->assertOk()
            ->assertJsonPath('data.payment_status', 'awaiting_verification');

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/rental-bookings/{$bookingId}/status", [
                'status' => 'confirmed',
                'payment_status' => 'paid',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'confirmed')
            ->assertJsonPath('data.payment_status', 'paid');
    }

    public function test_all_admins_see_incoming_qris_orders_and_can_accept_or_reject(): void
    {
        $customer = $this->makeUser(Role::CUSTOMER, 'buyer-qris@scaleverse.test');
        $superAdmin = $this->makeUser(Role::SUPER_ADMIN, 'owner-check@scaleverse.test');
        $admin2 = $this->makeUser(Role::ADMIN, 'admin2-check@scaleverse.test');

        $product = Product::firstOrFail();
        $initialStock = $product->stock;

        // Customer places 2 QRIS orders and confirms payment on Order #1
        $this->actingAs($customer, 'sanctum');
        $this->postJson('/api/v1/cart/items', ['product_id' => $product->id, 'quantity' => 1])->assertCreated();
        $order1 = $this->postJson('/api/v1/checkout', [
            'customer_name' => 'Collector One',
            'customer_email' => 'buyer-qris@scaleverse.test',
            'customer_phone' => '081111111111',
            'shipping_address' => 'Jl. Akihabara No. 1',
            'shipping_city' => 'Jakarta',
            'shipping_province' => 'DKI Jakarta',
            'shipping_postal_code' => '10110',
            'payment_method' => 'qris',
        ])->assertCreated();
        $order1Id = $order1->json('data.id');

        $this->postJson("/api/v1/orders/{$order1Id}/confirm-payment", ['payment_reference' => 'GOPAY-QR-101'])
            ->assertOk()
            ->assertJsonPath('data.payment_status', 'awaiting_verification');

        $this->postJson('/api/v1/cart/items', ['product_id' => $product->id, 'quantity' => 2])->assertCreated();
        $order2 = $this->postJson('/api/v1/checkout', [
            'customer_name' => 'Collector One',
            'customer_email' => 'buyer-qris@scaleverse.test',
            'customer_phone' => '081111111111',
            'shipping_address' => 'Jl. Akihabara No. 2',
            'shipping_city' => 'Bandung',
            'shipping_province' => 'Jawa Barat',
            'shipping_postal_code' => '40111',
            'payment_method' => 'qris',
        ])->assertCreated();
        $order2Id = $order2->json('data.id');

        // Both super_admin and admin see both orders in dashboard pending_approvals (awaiting_verification first)
        foreach ([$superAdmin, $admin2] as $adminUser) {
            $this->actingAs($adminUser, 'sanctum')
                ->getJson('/api/v1/admin/dashboard')
                ->assertOk()
                ->assertJsonPath('data.statistics.needs_approval_orders', 2)
                ->assertJsonPath('data.statistics.awaiting_verification_orders', 1)
                ->assertJsonPath('data.pending_approvals.0.id', $order1Id)
                ->assertJsonPath('data.pending_approvals.0.payment_reference', 'GOPAY-QR-101')
                ->assertJsonPath('data.pending_approvals.1.id', $order2Id);
        }

        // Admin filters /api/v1/admin/orders?payment_status=awaiting_verification
        $this->actingAs($admin2, 'sanctum')
            ->getJson('/api/v1/admin/orders?payment_status=awaiting_verification')
            ->assertOk()
            ->assertJsonPath('data.data.0.id', $order1Id)
            ->assertJsonPath('data.data.0.payment_status', 'awaiting_verification');

        // Admin2 accepts Order #1
        $this->actingAs($admin2, 'sanctum')
            ->patchJson("/api/v1/admin/orders/{$order1Id}/status", [
                'status' => 'processing',
                'payment_status' => 'paid',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'processing')
            ->assertJsonPath('data.payment_status', 'paid');

        // Customer's order history reflects accepted & paid status
        $this->actingAs($customer, 'sanctum')
            ->getJson("/api/v1/orders/{$order1Id}")
            ->assertOk()
            ->assertJsonPath('data.status', 'processing')
            ->assertJsonPath('data.payment_status', 'paid');

        // SuperAdmin sees activity log recording Admin2's approval
        $this->actingAs($superAdmin, 'sanctum')
            ->getJson('/api/v1/admin/activity-logs')
            ->assertOk()
            ->assertJsonPath('data.data.0.action', 'update_order_status');

        // SuperAdmin rejects Order #2 -> restores 2 stock units & clears needs_approval_orders
        $this->actingAs($superAdmin, 'sanctum')
            ->patchJson("/api/v1/admin/orders/{$order2Id}/status", [
                'status' => 'cancelled',
                'payment_status' => 'failed',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled')
            ->assertJsonPath('data.payment_status', 'failed');

        $this->assertSame($initialStock - 1, $product->fresh()->stock);

        $this->actingAs($admin2, 'sanctum')
            ->getJson('/api/v1/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('data.statistics.needs_approval_orders', 0)
            ->assertJsonPath('data.statistics.awaiting_verification_orders', 0);
    }

    private function makeUser(string $role, string $email): User
    {
        return User::create([
            'role_id' => Role::where('name', $role)->firstOrFail()->id,
            'name' => ucfirst($role),
            'email' => $email,
            'password' => 'Password123!',
            'is_active' => true,
        ]);
    }
}
