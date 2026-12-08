<?php

namespace Tests\Feature\Api\V1;

use App\Models\AppNotification;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ProductionEnhancementsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_shipping_rates_and_coupon_validation(): void
    {
        $jktRes = $this->getJson('/api/v1/shipping/rates?province=DKI+Jakarta')
            ->assertOk()
            ->assertJsonCount(5, 'data');

        $baliRes = $this->getJson('/api/v1/shipping/rates?province=Bali')
            ->assertOk()
            ->assertJsonCount(5, 'data');

        $jktReg = collect($jktRes->json('data'))->firstWhere('service', 'REG')['cost'];
        $baliReg = collect($baliRes->json('data'))->firstWhere('service', 'REG')['cost'];
        $pickup = collect($baliRes->json('data'))->firstWhere('service', 'PICKUP')['cost'];

        $this->assertGreaterThan($jktReg, $baliReg);
        $this->assertSame(0, (int) $pickup);

        $this->getJson('/api/v1/coupons')
            ->assertOk()
            ->assertJsonFragment(['code' => 'SCALEVERSENEW'])
            ->assertJsonFragment(['code' => 'DIORAMA50'])
            ->assertJsonFragment(['code' => 'COLLECTOR100']);

        $customer = $this->makeUser(Role::CUSTOMER, 'coupon-user@scaleverse.test');
        $this->actingAs($customer, 'sanctum');

        // 10% off on 600,000 = 60,000
        $this->postJson('/api/v1/coupons/validate', [
            'code' => 'SCALEVERSENEW',
            'subtotal' => 600000,
        ])->assertOk()
            ->assertJsonPath('data.discount_amount', 60000);

        // Minimum order violation on COLLECTOR100 (min 1,000,000)
        $this->postJson('/api/v1/coupons/validate', [
            'code' => 'COLLECTOR100',
            'subtotal' => 250000,
        ])->assertUnprocessable();
    }

    public function test_checkout_with_shipping_coupon_proof_tracking_notifications_and_reviews(): void
    {
        $customer = $this->makeUser(Role::CUSTOMER, 'enhanced-cust@scaleverse.test');
        $admin = $this->makeUser(Role::ADMIN, 'enhanced-admin@scaleverse.test');

        $product = Product::where('stock', '>=', 2)->firstOrFail();
        $unitPrice = (float) $product->price;
        $qty = $unitPrice < 250000 ? 2 : 1;
        $expectedSubtotal = round($unitPrice * $qty, 2);

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/v1/cart/items', ['product_id' => $product->id, 'quantity' => $qty])
            ->assertCreated();

        $checkout = $this->actingAs($customer, 'sanctum')
            ->postJson('/api/v1/checkout', [
                'customer_name' => 'Enhanced Buyer',
                'customer_email' => 'enhanced-cust@scaleverse.test',
                'customer_phone' => '081234567890',
                'shipping_address' => 'Jl. Sudirman No. 88',
                'shipping_city' => 'Jakarta Selatan',
                'shipping_province' => 'DKI Jakarta',
                'shipping_postal_code' => '12190',
                'payment_method' => 'qris',
                'shipping_courier' => 'JNE',
                'shipping_service' => 'REG',
                'coupon_code' => 'SCALEVERSENEW',
            ])
            ->assertCreated()
            ->assertJsonPath('data.shipping_courier', 'JNE')
            ->assertJsonPath('data.shipping_service', 'REG')
            ->assertJsonPath('data.coupon_code', 'SCALEVERSENEW');

        $orderId = $checkout->json('data.id');
        $shippingCost = (float) $checkout->json('data.shipping_cost');
        $discountAmount = (float) $checkout->json('data.discount_amount');
        $totalAmount = (float) $checkout->json('data.total_amount');

        $this->assertEquals(18000.0, $shippingCost);
        $this->assertGreaterThan(0, $discountAmount);
        $this->assertEquals(round($expectedSubtotal - $discountAmount + $shippingCost, 2), $totalAmount);

        // Confirm QRIS payment with data URL proof image -> notifies admin
        $sampleProof = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
        $this->actingAs($customer, 'sanctum')
            ->postJson("/api/v1/orders/{$orderId}/confirm-payment", [
                'payment_reference' => 'GOPAY-8877',
                'payment_proof_image' => $sampleProof,
            ])
            ->assertOk()
            ->assertJsonPath('data.payment_status', 'awaiting_verification')
            ->assertJsonPath('data.payment_proof_image', $sampleProof);

        $this->assertTrue(
            AppNotification::where('user_id', $admin->id)->exists(),
            'Admin should receive notification on new order / proof submission.'
        );

        // Admin ships order with tracking number -> notifies customer
        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/orders/{$orderId}/status", [
                'status' => 'shipped',
                'payment_status' => 'paid',
                'tracking_number' => 'JNE99887766',
                'shipping_courier' => 'JNE',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'shipped')
            ->assertJsonPath('data.tracking_number', 'JNE99887766');

        $notifRes = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/v1/notifications')
            ->assertOk();

        $this->assertGreaterThanOrEqual(1, (int) $notifRes->json('data.unread_count'));
        $firstNotifId = $notifRes->json('data.notifications.0.id');

        $this->actingAs($customer, 'sanctum')
            ->patchJson("/api/v1/notifications/{$firstNotifId}/read")
            ->assertOk();

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/v1/notifications/read-all')
            ->assertOk();

        $afterRead = $this->actingAs($customer, 'sanctum')
            ->getJson('/api/v1/notifications')
            ->assertOk();
        $this->assertSame(0, (int) $afterRead->json('data.unread_count'));

        // Customer submits product review -> verified purchase
        $this->actingAs($customer, 'sanctum')
            ->postJson("/api/v1/products/{$product->id}/reviews", [
                'rating' => 5,
                'comment' => 'Detail miniatur dan kemasan sangat rapi!',
            ])
            ->assertCreated()
            ->assertJsonPath('data.is_verified_purchase', true)
            ->assertJsonPath('data.rating', 5);

        $this->getJson("/api/v1/catalog/products/{$product->slug}/reviews")
            ->assertOk()
            ->assertJsonFragment(['comment' => 'Detail miniatur dan kemasan sangat rapi!']);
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
