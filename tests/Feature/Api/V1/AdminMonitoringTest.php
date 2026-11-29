<?php

namespace Tests\Feature\Api\V1;

use App\Models\Cart;
use App\Models\CartItem;
use App\Models\Category;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminMonitoringTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
    }

    public function test_admin_can_monitor_dashboard_carts_orders_and_activity(): void
    {
        $admin = $this->user(Role::ADMIN, 'admin@example.test');
        $customer = $this->user(Role::CUSTOMER, 'customer@example.test');
        $product = Product::create(['category_id' => Category::create(['name' => 'Figures', 'slug' => 'figures'])->id, 'name' => 'Test Figure', 'slug' => 'test-figure', 'sku' => 'FIG-001', 'price' => 1200, 'stock' => 3]);
        $cart = Cart::create(['user_id' => $customer->id, 'status' => 'active']);
        CartItem::create(['cart_id' => $cart->id, 'product_id' => $product->id, 'quantity' => 2, 'unit_price' => 1200]);
        $order = Order::create(['order_number' => 'ORD-001', 'user_id' => $customer->id, 'total_amount' => 1200, 'payment_status' => 'pending', 'status' => 'pending']);
        OrderItem::create(['order_id' => $order->id, 'product_id' => $product->id, 'product_name' => $product->name, 'product_sku' => $product->sku, 'quantity' => 1, 'unit_price' => 1200, 'subtotal' => 1200]);
        $token = $admin->createToken('test')->plainTextToken;

        $this->withToken($token)->getJson('/api/v1/admin/dashboard')->assertOk()->assertJsonPath('data.statistics.active_carts', 1);
        $this->withToken($token)->getJson('/api/v1/admin/carts?status=active')->assertOk()->assertJsonPath('data.data.0.customer.email', $customer->email);
        $this->withToken($token)->getJson('/api/v1/admin/carts/'.$cart->id)->assertOk()->assertJsonPath('data.estimated_total', 2400);
        $this->withToken($token)->getJson('/api/v1/admin/orders?search=ORD-001')->assertOk()->assertJsonPath('data.data.0.order_number', 'ORD-001');
        $this->withToken($token)->getJson('/api/v1/admin/orders/'.$order->id)->assertOk()->assertJsonPath('data.order_number', 'ORD-001');
        $this->withToken($token)->getJson('/api/v1/admin/activity-logs')->assertOk()->assertJsonCount(2, 'data.data');
    }

    public function test_customer_cannot_access_monitoring_endpoints(): void
    {
        $customer = $this->user(Role::CUSTOMER, 'blocked@example.test');
        $this->withToken($customer->createToken('test')->plainTextToken)->getJson('/api/v1/admin/dashboard')->assertForbidden();
    }

    private function user(string $role, string $email): User
    {
        return User::create(['role_id' => Role::where('name', $role)->firstOrFail()->id, 'name' => $role, 'email' => $email, 'password' => 'Password123!', 'is_active' => true]);
    }
}
