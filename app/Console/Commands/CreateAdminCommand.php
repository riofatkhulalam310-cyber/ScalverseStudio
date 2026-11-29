<?php

namespace App\Console\Commands;

use App\Models\Role;
use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;

class CreateAdminCommand extends Command
{
    protected $signature = 'scaleverse:create-admin
                            {--name= : Full name of the admin}
                            {--email= : Email address of the admin}
                            {--role=admin : Role name (super_admin or admin)}
                            {--password= : Password (if omitted, prompts securely)}';

    protected $description = 'Create a personal Scaleverse Studio admin account without hardcoded default passwords.';

    public function handle(): int
    {
        $name = $this->option('name') ?: $this->ask('Admin Name (e.g. Owner, Admin 2, Admin 3)');
        $email = $this->option('email') ?: $this->ask('Admin Email');
        $roleName = $this->option('role') ?: $this->choice('Role', [Role::SUPER_ADMIN, Role::ADMIN], 1);
        $password = $this->option('password') ?: $this->secret('Admin Password (min 8 chars)');

        $validator = Validator::make([
            'name' => $name,
            'email' => $email,
            'role' => $roleName,
            'password' => $password,
        ], [
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'role' => ['required', 'in:super_admin,admin'],
            'password' => ['required', 'string', 'min:8'],
        ]);

        if ($validator->fails()) {
            foreach ($validator->errors()->all() as $error) {
                $this->error($error);
            }

            return self::FAILURE;
        }

        $role = Role::where('name', $roleName)->first();

        if (! $role) {
            $this->error("Role '{$roleName}' not found. Run php artisan db:seed --class=RoleSeeder first.");

            return self::FAILURE;
        }

        $admin = User::create([
            'role_id' => $role->id,
            'name' => $name,
            'email' => $email,
            'password' => Hash::make($password),
            'is_active' => true,
            'email_verified_at' => now(),
        ]);

        $this->info("Admin account created: {$admin->name} ({$admin->email}) as {$role->display_name}.");

        return self::SUCCESS;
    }
}
