<?php

namespace Tests\Feature\Api\V1;

use App\Models\Category;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CatalogAndWishlistTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_public_home_and_catalog_filters_work(): void
    {
        $this->getJson('/api/v1/catalog/home')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonStructure([
                'data' => [
                    'featured_products',
                    'new_arrivals',
                    'popular_products',
                    'categories',
                    'featured_rentals',
                    'featured_packages',
                    'stats' => ['total_products', 'total_categories', 'total_rentals', 'total_packages'],
                ],
            ]);

        $this->getJson('/api/v1/catalog/products?search=Itachi&in_stock=1&sort=popular')
            ->assertOk()
            ->assertJsonPath('data.0.slug', 'itachi-uchiha-akatsuki-ver-1-7');

        $this->getJson('/api/v1/catalog/products/itachi-uchiha-akatsuki-ver-1-7')
            ->assertOk()
            ->assertJsonPath('data.discount_percent', 15);
    }

    public function test_in_stock_filter_excludes_zero_stock_products(): void
    {
        $cat = Category::firstOrFail();
        Product::create([
            'category_id' => $cat->id,
            'name' => 'Sold Out Collectible',
            'slug' => 'sold-out-collectible',
            'sku' => 'SOLD-01',
            'price' => 500000,
            'stock' => 0,
            'is_active' => true,
        ]);

        $res = $this->getJson('/api/v1/catalog/products?search=Sold%20Out&in_stock=1')->assertOk();
        $this->assertCount(0, $res->json('data'));
    }

    public function test_customer_can_toggle_wishlist(): void
    {
        $customerRole = Role::where('name', Role::CUSTOMER)->firstOrFail();
        $customer = User::create([
            'role_id' => $customerRole->id,
            'name' => 'Collector',
            'email' => 'wish@scaleverse.test',
            'password' => 'Password123!',
            'is_active' => true,
        ]);
        $product = Product::firstOrFail();

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/v1/wishlist/toggle', ['product_id' => $product->id])
            ->assertOk()
            ->assertJsonPath('data.wishlisted', true);

        $this->actingAs($customer, 'sanctum')
            ->getJson('/api/v1/wishlist')
            ->assertOk()
            ->assertJsonPath('data.product_ids.0', $product->id);

        $this->actingAs($customer, 'sanctum')
            ->postJson('/api/v1/wishlist/toggle', ['product_id' => $product->id])
            ->assertOk()
            ->assertJsonPath('data.wishlisted', false);
    }
}
