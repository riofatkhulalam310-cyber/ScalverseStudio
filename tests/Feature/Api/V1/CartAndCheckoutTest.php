<?php

namespace Tests\Feature\Api\V1;

use App\Models\Package;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CartAndCheckoutTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_cart_validates_stock_and_checkout_creates_atomic_order(): void
    {
        $customer = $this->customer('buyer@scaleverse.test');
        $product = Product::where('slug', 'itachi-uchiha-akatsuki-ver-1-7')->firstOrFail();
        $package = Package::where('slug', 'itachi-akatsuki-crimson-shrine-bundle')->firstOrFail();
        $initialProductStock = $product->stock;
        $initialPackageStock = $package->stock;

        $this->actingAs($customer, 'sanctum');

        // Reject oversell attempt in cart
        $this->postJson('/api/v1/cart/items', [
            'product_id' => $product->id,
            'quantity' => $initialProductStock + 5,
        ])->assertUnprocessable();

        // Add product + package
        $this->postJson('/api/v1/cart/items', [
            'product_id' => $product->id,
            'quantity' => 2,
        ])->assertCreated()->assertJsonPath('data.item_count', 2);

        $this->postJson('/api/v1/cart/packages', [
            'package_id' => $package->id,
            'quantity' => 1,
        ])->assertCreated()->assertJsonPath('data.item_count', 3);

        $expectedTotal = (2 * (float) $product->price) + (float) $package->price;

        // Checkout ignores any client-tampered total
        $checkout = $this->postJson('/api/v1/checkout', [
            'customer_name' => 'Aoi Collector',
            'customer_email' => 'buyer@scaleverse.test',
            'customer_phone' => '081234567890',
            'shipping_address' => 'Jl. Akihabara No. 7',
            'shipping_city' => 'Jakarta',
            'shipping_province' => 'DKI Jakarta',
            'shipping_postal_code' => '12345',
            'payment_method' => 'bank_transfer',
            'total_amount' => 1, // attempted tamper
        ])->assertCreated()
            ->assertJsonPath('data.status', 'pending');

        $this->assertEquals($expectedTotal, $checkout->json('data.total_amount'));
        $this->assertSame($initialProductStock - 2, $product->fresh()->stock);
        $this->assertSame($initialPackageStock - 1, $package->fresh()->stock);

        // Cart is now empty/fresh
        $this->getJson('/api/v1/cart')->assertOk()->assertJsonPath('data.item_count', 0);

        // Customer order history shows order
        $orderId = $checkout->json('data.id');
        $this->getJson('/api/v1/orders')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson("/api/v1/orders/{$orderId}")->assertOk()->assertJsonCount(2, 'data.items');

        // Other customer cannot view this order
        $other = $this->customer('other@scaleverse.test');
        $this->actingAs($other, 'sanctum')->getJson("/api/v1/orders/{$orderId}")->assertForbidden();
    }

    private function customer(string $email): User
    {
        return User::create([
            'role_id' => Role::where('name', Role::CUSTOMER)->firstOrFail()->id,
            'name' => 'Customer',
            'email' => $email,
            'password' => 'Password123!',
            'is_active' => true,
        ]);
    }
}
