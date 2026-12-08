<?php

namespace Tests\Feature\Api\V1;

use App\Models\Category;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use App\Models\UserInteraction;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class RecommendationFypTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(DatabaseSeeder::class);
    }

    public function test_cold_start_returns_in_stock_popular_products_and_filters_out_of_stock(): void
    {
        $zeroProduct = Product::create([
            'category_id' => Category::firstOrFail()->id,
            'sub_category' => 'out-stock-sub',
            'name' => 'Sold Out Rare Statue',
            'slug' => 'sold-out-rare-statue',
            'sku' => 'SVS-SOLDOUT-00',
            'price' => 990000,
            'stock' => 0,
            'sales_count' => 9999,
            'is_featured' => true,
            'is_active' => true,
        ]);

        $res = $this->getJson('/api/v1/recommendations/fyp?session_id=fresh_cold_start_guest&limit=20')
            ->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('dominant_intent.is_cold_start', true)
            ->assertJsonCount(20, 'data');

        $ids = collect($res->json('data'))->pluck('id')->all();
        $this->assertNotContains($zeroProduct->id, $ids);
        $this->assertSame('trending_popular', $res->json('data.0.match_reason'));
    }

    public function test_fyp_scores_prioritize_recent_category_with_time_decay_and_70_20_10_blending(): void
    {
        $diecastCat = Category::where('slug', 'diecast')->firstOrFail();
        $dioramaCat = Category::where('slug', 'miniature-diorama')->firstOrFail();
        $diecastProd = Product::where('category_id', $diecastCat->id)->firstOrFail();
        $dioramaProd = Product::where('category_id', $dioramaCat->id)->firstOrFail();

        $user = User::create([
            'role_id' => Role::where('name', Role::CUSTOMER)->firstOrFail()->id,
            'name' => 'FYP Collector',
            'email' => 'fyp-buyer@scaleverse.test',
            'password' => 'Password123!',
            'is_active' => true,
        ]);

        // Old interaction 120 hours ago (should decay heavily compared to fresh interactions)
        UserInteraction::create([
            'user_id' => $user->id,
            'product_id' => $dioramaProd->id,
            'category_id' => $dioramaCat->id,
            'event_type' => 'view',
            'created_at' => now()->subHours(120),
        ]);

        // Recent strong interactions in Diecast (purchase + search)
        $this->actingAs($user, 'sanctum')
            ->postJson('/api/v1/interactions', [
                'event_type' => 'search',
                'category_id' => $diecastCat->id,
                'search_query' => 'gundam diecast',
            ])
            ->assertCreated();

        $this->actingAs($user, 'sanctum')
            ->postJson('/api/v1/interactions', [
                'event_type' => 'purchase',
                'product_id' => $diecastProd->id,
                'category_id' => $diecastCat->id,
            ])
            ->assertCreated();

        $res = $this->actingAs($user, 'sanctum')
            ->getJson('/api/v1/recommendations/fyp?limit=20')
            ->assertOk()
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('dominant_intent.is_cold_start', false)
            ->assertJsonPath('dominant_intent.category', $diecastCat->name);

        $data = collect($res->json('data'));
        // Top recommended product must come from dominant intent (diecast or gundam keyword)
        $this->assertSame($diecastCat->id, $data->first()['category_id']);
        $this->assertSame('dominant', $data->first()['blend_bucket']);
        $this->assertGreaterThan($data->last()['relevance_score'], $data->first()['relevance_score']);

        // Feed blending should include both complementary and discovery buckets alongside dominant
        $buckets = $data->pluck('blend_bucket')->unique()->values()->all();
        $this->assertContains('dominant', $buckets);
        $this->assertContains('complementary', $buckets);
        $this->assertContains('discovery', $buckets);
    }

    public function test_guest_interactions_merge_into_user_on_login_and_register(): void
    {
        $sid = 'guest_merge_test_991';
        $dioramaCat = Category::where('slug', 'miniature-diorama')->firstOrFail();
        $dioramaProd = Product::where('category_id', $dioramaCat->id)->firstOrFail();

        // Guest records a cart/view interaction before logging in
        $this->postJson('/api/v1/interactions', [
            'session_id' => $sid,
            'event_type' => 'cart',
            'product_id' => $dioramaProd->id,
        ])->assertCreated();

        $this->postJson('/api/v1/interactions', [
            'session_id' => $sid,
            'event_type' => 'search',
            'search_query' => 'diorama led',
        ])->assertCreated();

        // User registers with session_id -> interactions merge
        $reg = $this->postJson('/api/v1/auth/register', [
            'name' => 'Merged Collector',
            'email' => 'merged-fyp@scaleverse.test',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
            'session_id' => $sid,
        ])->assertCreated();

        $token = $reg->json('data.token');
        $userId = $reg->json('data.user.id');

        $this->assertDatabaseHas('user_interactions', [
            'session_id' => $sid,
            'user_id' => $userId,
            'event_type' => 'cart',
        ]);

        // Fetch FYP strictly using user auth token (without session_id query param)
        $this->withToken($token)
            ->getJson('/api/v1/recommendations/fyp?limit=10')
            ->assertOk()
            ->assertJsonPath('dominant_intent.is_cold_start', false)
            ->assertJsonPath('dominant_intent.category', $dioramaCat->name);
    }
}
