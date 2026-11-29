<?php

namespace Tests\Feature\Api\V1;

use App\Models\Category;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_admin_can_crud_products_packages_rentals_and_update_order_status(): void
    {
        $admin = $this->makeUser(Role::ADMIN, 'mgr@scaleverse.test');
        $customer = $this->makeUser(Role::CUSTOMER, 'cust-mgr@scaleverse.test');
        $category = Category::firstOrFail();

        $this->actingAs($admin, 'sanctum');

        // Product CRUD + stock update
        $prod = $this->postJson('/api/v1/admin/products', [
            'category_id' => $category->id,
            'name' => 'Admin Created Statue',
            'sku' => 'ADM-STATUE-01',
            'price' => 1500000,
            'compare_at_price' => 1750000,
            'stock' => 10,
            'is_featured' => true,
        ])->assertCreated()->assertJsonPath('data.sku', 'ADM-STATUE-01');

        $prodId = $prod->json('data.id');
        $this->patchJson("/api/v1/admin/products/{$prodId}/stock", ['stock' => 25])
            ->assertOk()
            ->assertJsonPath('data.stock', 25);

        // Package CRUD with components
        $pkg = $this->postJson('/api/v1/admin/packages', [
            'category_id' => $category->id,
            'name' => 'Admin Bundle Diorama',
            'sku' => 'ADM-PKG-01',
            'package_type' => 'character_diorama',
            'price' => 2000000,
            'stock' => 5,
            'availability_status' => 'pre_order',
            'preorder_estimate' => '2 Weeks',
            'components' => [
                ['product_id' => $prodId, 'component_name' => 'Statue', 'component_type' => 'figure', 'quantity' => 1],
                ['component_name' => 'Obsidian Pedestal', 'component_type' => 'display_base', 'quantity' => 1],
            ],
        ])->assertCreated()->assertJsonCount(2, 'data.components');

        // Rental Item CRUD
        $this->postJson('/api/v1/admin/rentals', [
            'category_id' => $category->id,
            'name' => 'Admin Rental Statue',
            'sku' => 'ADM-RNT-01',
            'daily_rate' => 120000,
            'deposit_amount' => 300000,
            'total_units' => 3,
        ])->assertCreated()->assertJsonPath('data.total_units', 3);

        // Order status update + stock restore on cancel
        $product = Product::findOrFail($prodId);
        $order = Order::create([
            'order_number' => 'SVS-TEST-CANCEL',
            'user_id' => $customer->id,
            'total_amount' => 1500000,
            'payment_status' => 'pending',
            'status' => 'pending',
        ]);
        OrderItem::create([
            'order_id' => $order->id,
            'item_type' => 'product',
            'product_id' => $product->id,
            'product_name' => $product->name,
            'product_sku' => $product->sku,
            'quantity' => 3,
            'unit_price' => 500000,
            'subtotal' => 1500000,
        ]);

        $this->patchJson("/api/v1/admin/orders/{$order->id}/status", ['status' => 'cancelled'])
            ->assertOk()
            ->assertJsonPath('data.status', 'cancelled');

        $this->assertSame(28, $product->fresh()->stock);

        // Customer cannot access admin routes
        $this->actingAs($customer, 'sanctum');
        $this->postJson('/api/v1/admin/products', [])->assertForbidden();
        $this->postJson('/api/v1/admin/packages', [])->assertForbidden();
        $this->postJson('/api/v1/admin/rentals', [])->assertForbidden();
        $this->patchJson("/api/v1/admin/orders/{$order->id}/status", ['status' => 'paid'])->assertForbidden();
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
