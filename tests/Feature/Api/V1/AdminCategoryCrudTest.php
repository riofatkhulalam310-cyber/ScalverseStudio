<?php

namespace Tests\Feature\Api\V1;

use App\Models\Category;
use App\Models\Product;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminCategoryCrudTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void { parent::setUp(); $this->seed(RoleSeeder::class); }

    public function test_admin_can_create_read_update_and_delete_category(): void
    {
        $admin = $this->makeUser(Role::ADMIN);
        $this->actingAs($admin, 'sanctum');
        $created = $this->postJson('/api/v1/admin/categories', ['name' => 'Scale Figures', 'description' => 'Premium figures'])
            ->assertCreated()->assertJsonPath('success', true)->assertJsonPath('data.slug', 'scale-figures');
        $id = $created->json('data.id');
        $this->getJson('/api/v1/admin/categories')->assertOk()->assertJsonPath('data.0.name', 'Scale Figures');
        $this->getJson("/api/v1/admin/categories/{$id}")->assertOk()->assertJsonPath('data.description', 'Premium figures');
        $this->putJson("/api/v1/admin/categories/{$id}", ['name' => 'Scale Figures Updated', 'description' => 'Updated'])
            ->assertOk()->assertJsonPath('data.slug', 'scale-figures-updated');
        $this->deleteJson("/api/v1/admin/categories/{$id}")->assertOk();
        $this->assertDatabaseMissing('categories', ['id' => $id]);
    }

    public function test_category_name_is_required_and_unique(): void
    {
        $this->actingAs($this->makeUser(Role::ADMIN), 'sanctum');
        $this->postJson('/api/v1/admin/categories', [])->assertUnprocessable()->assertJsonValidationErrors('name');
        $this->postJson('/api/v1/admin/categories', ['name' => 'Figures'])->assertCreated();
        $this->postJson('/api/v1/admin/categories', ['name' => 'Figures'])->assertUnprocessable()->assertJsonValidationErrors('name');
    }

    public function test_category_in_use_cannot_be_deleted_and_customer_is_forbidden(): void
    {
        $category = Category::create(['name' => 'Figures', 'slug' => 'figures']);
        Product::create(['category_id' => $category->id, 'name' => 'Sample Figure', 'slug' => 'sample-figure', 'sku' => 'SAMPLE-01', 'price' => 100, 'stock' => 2]);
        $this->actingAs($this->makeUser(Role::ADMIN), 'sanctum');
        $this->deleteJson("/api/v1/admin/categories/{$category->id}")->assertUnprocessable()->assertJsonValidationErrors('category');
        $this->assertDatabaseHas('categories', ['id' => $category->id]);
        $this->actingAs($this->makeUser(Role::CUSTOMER), 'sanctum');
        $this->getJson('/api/v1/admin/categories')->assertForbidden();
        $this->postJson('/api/v1/admin/categories', ['name' => 'Blocked'])->assertForbidden();
    }

    public function test_public_category_catalog_remains_available(): void
    {
        Category::create(['name' => 'Figures', 'slug' => 'figures']);
        $this->getJson('/api/v1/catalog/categories')->assertOk()->assertJsonPath('data.0.name', 'Figures');
    }

    private function makeUser(string $role): User
    {
        return User::create(['role_id' => Role::where('name', $role)->firstOrFail()->id, 'name' => ucfirst($role), 'email' => uniqid($role). '@example.test', 'password' => 'Password123!', 'is_active' => true]);
    }
}
