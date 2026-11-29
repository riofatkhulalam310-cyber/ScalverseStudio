<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Package;
use App\Models\Product;
use Illuminate\Database\Seeder;

class PackageSeeder extends Seeder
{
    public function run(): void
    {
        $dioramaCat = Category::where('slug', 'miniature-diorama')->first();
        $figureCat = Category::where('slug', 'scale-figures')->first();
        $itachi = Product::where('slug', 'itachi-uchiha-akatsuki-ver-1-7')->first();
        $gojo = Product::where('slug', 'gojo-jujutsu-kaisen-sh-figuarts')->first();
        $luffy = Product::where('slug', 'monkey-d-luffy-gear-5')->first();

        $packages = [
            [
                'category_id' => $dioramaCat?->id ?? $figureCat?->id,
                'name' => 'Itachi Akatsuki + Crimson Shrine Diorama Base',
                'slug' => 'itachi-akatsuki-crimson-shrine-bundle',
                'sku' => 'PKG-ITACHI-SHRINE',
                'package_type' => 'character_diorama',
                'description' => 'Complete collector centerpiece combining the 1/7 Itachi Uchiha Akatsuki statue with our hand-weathered LED Torii shrine diorama base.',
                'image_url' => '/images/scaleverse/diorama_package.jpg',
                'price' => 1390000,
                'compare_at_price' => 1680000,
                'stock' => 7,
                'availability_status' => Package::AVAILABILITY_READY,
                'preorder_estimate' => null,
                'is_featured' => true,
                'components' => [
                    ['product_id' => $itachi?->id, 'component_name' => 'Itachi Uchiha 1/7 Akatsuki Statue', 'component_type' => 'figure', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'Crimson Shrine Torii Diorama Base (LED)', 'component_type' => 'diorama_base', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'Akatsuki Metal Nameplate', 'component_type' => 'accessory', 'quantity' => 1],
                ],
            ],
            [
                'category_id' => $dioramaCat?->id ?? $figureCat?->id,
                'name' => 'Gojo Satoru + Shibuya Station Room Set',
                'slug' => 'gojo-shibuya-room-set',
                'sku' => 'PKG-GOJO-SHIBUYA',
                'package_type' => 'figure_room_set',
                'description' => 'Articulated Gojo Satoru paired with an architectural Shibuya subway platform room box featuring magnetic walls and cold-white LED strips.',
                'image_url' => '/images/scaleverse/hero_anime_banner.jpg',
                'price' => 1650000,
                'compare_at_price' => 1950000,
                'stock' => 5,
                'availability_status' => Package::AVAILABILITY_READY,
                'preorder_estimate' => null,
                'is_featured' => true,
                'components' => [
                    ['product_id' => $gojo?->id, 'component_name' => 'Gojo Satoru SH Figuarts 1/12', 'component_type' => 'figure', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'Shibuya Subway Architectural Room Set', 'component_type' => 'room_set', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'Infinity Domain Effect Backdrop', 'component_type' => 'effect', 'quantity' => 1],
                ],
            ],
            [
                'category_id' => $dioramaCat?->id ?? $figureCat?->id,
                'name' => 'Night Vigilante + Metro City Rooftop Diorama',
                'slug' => 'vigilante-metro-city-diorama',
                'sku' => 'PKG-HERO-CITY',
                'package_type' => 'superhero_city',
                'description' => 'Urban vigilante figure perched atop a 1/12 brick rooftop diorama complete with neon billboard, AC unit, and weathered water tower.',
                'image_url' => '/images/scaleverse/rental_miniature.jpg',
                'price' => 1780000,
                'compare_at_price' => 2100000,
                'stock' => 4,
                'availability_status' => Package::AVAILABILITY_READY,
                'preorder_estimate' => null,
                'is_featured' => true,
                'components' => [
                    ['product_id' => null, 'component_name' => 'Midnight Vigilante 1/12 Poseable Figure', 'component_type' => 'figure', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'Metro City Rooftop Neon Diorama', 'component_type' => 'city_diorama', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'USB-C Micro Streetlight Kit', 'component_type' => 'lighting', 'quantity' => 1],
                ],
            ],
            [
                'category_id' => $figureCat?->id,
                'name' => 'Luffy Gear 5 + Cloud Acrylic Display Base',
                'slug' => 'luffy-gear-5-display-base',
                'sku' => 'PKG-LUFFY-BASE',
                'package_type' => 'character_display_base',
                'description' => 'Gear 5 Luffy figure bundled with an engraved black acrylic & illuminated cloud display pedestal and dustproof cover.',
                'image_url' => '/images/scaleverse/figure_luffy.jpg',
                'price' => 1290000,
                'compare_at_price' => 1500000,
                'stock' => 10,
                'availability_status' => Package::AVAILABILITY_PREORDER,
                'preorder_estimate' => 'Est. Shipping Q1 2027',
                'is_featured' => true,
                'components' => [
                    ['product_id' => $luffy?->id, 'component_name' => 'Monkey D. Luffy Gear 5 Figure', 'component_type' => 'figure', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'Engraved Obsidian Acrylic Display Base', 'component_type' => 'display_base', 'quantity' => 1],
                ],
            ],
            [
                'category_id' => $dioramaCat?->id,
                'name' => 'Custom 1/7 Character + Bespoke Environment Studio',
                'slug' => 'custom-figure-bespoke-environment',
                'sku' => 'PKG-CUSTOM-ENV',
                'package_type' => 'custom_bundle',
                'description' => 'Commissioned 1/7 custom resin character matched with a custom-built terrain environment crafted to your scene brief.',
                'image_url' => '/images/scaleverse/community_promo.jpg',
                'price' => 2850000,
                'compare_at_price' => null,
                'stock' => 3,
                'availability_status' => Package::AVAILABILITY_PREORDER,
                'preorder_estimate' => '21–30 Production Days',
                'is_featured' => false,
                'components' => [
                    ['product_id' => null, 'component_name' => 'Custom 8K Resin 1/7 Character Sculpt', 'component_type' => 'custom_figure', 'quantity' => 1],
                    ['product_id' => null, 'component_name' => 'Custom Terrain & Environment Case', 'component_type' => 'custom_environment', 'quantity' => 1],
                ],
            ],
        ];

        foreach ($packages as $pkgData) {
            $components = $pkgData['components'];
            unset($pkgData['components']);
            $pkgData['is_active'] = true;

            $package = Package::updateOrCreate(['slug' => $pkgData['slug']], $pkgData);
            if ($package->components()->count() === 0) {
                foreach ($components as $comp) {
                    $package->components()->create($comp);
                }
            }
        }
    }
}
