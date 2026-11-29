<?php

namespace Tests\Feature\Api\V1;

use App\Models\AdminActivityLog;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
    }

    public function test_health_endpoint_returns_operational_status(): void
    {
        $response = $this->getJson('/api/v1/health');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.tagline', 'Collect Your Universe.');
    }

    public function test_customer_can_register_and_receive_sanctum_token(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'Aoi Takahashi',
            'email' => 'aoi@example.com',
            'phone' => '081234567890',
            'password' => 'SecretPass123!',
            'password_confirmation' => 'SecretPass123!',
        ]);

        $response->assertCreated()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.user.email', 'aoi@example.com')
            ->assertJsonPath('data.user.role.name', Role::CUSTOMER)
            ->assertJsonStructure([
                'data' => ['user', 'token', 'token_type'],
            ]);

        $user = User::where('email', 'aoi@example.com')->firstOrFail();
        $this->assertNotSame('SecretPass123!', $user->password);
        $this->assertTrue(Hash::check('SecretPass123!', $user->password));
    }

    public function test_customer_can_login_and_fetch_profile_and_logout(): void
    {
        $customerRole = Role::where('name', Role::CUSTOMER)->firstOrFail();
        User::create([
            'role_id' => $customerRole->id,
            'name' => 'Ren Sato',
            'email' => 'ren@example.com',
            'password' => 'Collector99!',
            'is_active' => true,
        ]);

        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'ren@example.com',
            'password' => 'Collector99!',
        ]);

        $login->assertOk()->assertJsonPath('success', true);
        $token = $login->json('data.token');

        $this->withToken($token)
            ->getJson('/api/v1/auth/me')
            ->assertOk()
            ->assertJsonPath('data.email', 'ren@example.com');

        $this->withToken($token)
            ->postJson('/api/v1/auth/logout')
            ->assertOk()
            ->assertJsonPath('success', true);
    }

    public function test_customer_is_blocked_from_admin_login_and_admin_routes(): void
    {
        $customerRole = Role::where('name', Role::CUSTOMER)->firstOrFail();
        $customer = User::create([
            'role_id' => $customerRole->id,
            'name' => 'Customer User',
            'email' => 'cust@example.com',
            'password' => 'CustomerPass123!',
            'is_active' => true,
        ]);

        $this->postJson('/api/v1/auth/admin/login', [
            'email' => 'cust@example.com',
            'password' => 'CustomerPass123!',
        ])->assertForbidden();

        $token = $customer->createToken('test')->plainTextToken;

        $this->withToken($token)
            ->getJson('/api/v1/admin/me')
            ->assertForbidden();
    }

    public function test_multi_admin_accounts_can_authenticate_and_are_logged(): void
    {
        $superAdminRole = Role::where('name', Role::SUPER_ADMIN)->firstOrFail();
        $adminRole = Role::where('name', Role::ADMIN)->firstOrFail();

        User::create([
            'role_id' => $superAdminRole->id,
            'name' => 'Owner Scaleverse',
            'email' => 'owner@scaleverse.test',
            'password' => 'OwnerSecure123!',
            'is_active' => true,
        ]);

        User::create([
            'role_id' => $adminRole->id,
            'name' => 'Admin 2',
            'email' => 'admin2@scaleverse.test',
            'password' => 'AdminTwo123!',
            'is_active' => true,
        ]);

        $ownerLogin = $this->postJson('/api/v1/auth/admin/login', [
            'email' => 'owner@scaleverse.test',
            'password' => 'OwnerSecure123!',
        ]);
        $ownerLogin->assertOk()->assertJsonPath('data.user.role.name', Role::SUPER_ADMIN);

        $admin2Login = $this->postJson('/api/v1/auth/admin/login', [
            'email' => 'admin2@scaleverse.test',
            'password' => 'AdminTwo123!',
        ]);
        $admin2Login->assertOk()->assertJsonPath('data.user.role.name', Role::ADMIN);

        $this->withToken($admin2Login->json('data.token'))
            ->getJson('/api/v1/admin/me')
            ->assertOk()
            ->assertJsonPath('data.name', 'Admin 2');

        $this->assertSame(2, AdminActivityLog::where('action', 'admin_login')->count());
    }

    public function test_customer_can_request_and_reset_password(): void
    {
        $customerRole = Role::where('name', Role::CUSTOMER)->firstOrFail();
        $user = User::create([
            'role_id' => $customerRole->id,
            'name' => 'Reset User',
            'email' => 'reset@example.com',
            'password' => 'OldPassword123!',
            'is_active' => true,
        ]);

        $this->postJson('/api/v1/auth/forgot-password', [
            'email' => 'reset@example.com',
        ])->assertOk()->assertJsonPath('success', true);

        $token = Password::broker()->createToken($user);

        $this->postJson('/api/v1/auth/reset-password', [
            'token' => $token,
            'email' => 'reset@example.com',
            'password' => 'NewPassword123!',
            'password_confirmation' => 'NewPassword123!',
        ])->assertOk()->assertJsonPath('success', true);

        $this->postJson('/api/v1/auth/login', [
            'email' => 'reset@example.com',
            'password' => 'NewPassword123!',
        ])->assertOk();
    }
}
