<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $this->call([
            RoleSeeder::class,
            ProductSeeder::class,
            FypCatalogSeeder::class,
            PackageSeeder::class,
            RentalSeeder::class,
            EnhancementSeeder::class,
        ]);
    }
}
