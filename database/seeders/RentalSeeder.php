<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\RentalItem;
use Illuminate\Database\Seeder;

class RentalSeeder extends Seeder
{
    public function run(): void
    {
        $cats = Category::pluck('id', 'slug');

        $items = [
            [
                'category_id' => $cats['scale-figures'] ?? null,
                'name' => 'Itachi Uchiha 1/4 Museum Polystone Statue',
                'slug' => 'rental-itachi-1-4-museum-statue',
                'sku' => 'RNT-ITACHI-1-4',
                'series' => 'Naruto Shippuden',
                'scale' => '1/4',
                'description' => 'Museum-scale polystone statue ideal for anime conventions, studio photography, and boutique showcase events. Includes flight case.',
                'image_url' => '/images/scaleverse/hero_anime_banner.jpg',
                'daily_rate' => 175000,
                'deposit_amount' => 500000,
                'total_units' => 2,
                'is_featured' => true,
            ],
            [
                'category_id' => $cats['diecast'] ?? null,
                'name' => 'RX-78-2 Chogokin Metal Structure Display Unit',
                'slug' => 'rental-rx78-chogokin-display',
                'sku' => 'RNT-RX78-CHOGOKIN',
                'series' => 'Mobile Suit Gundam',
                'scale' => '1/60',
                'description' => 'Precision metal mecha collectible with powered hangar bay lighting for product shoots, exhibitions, and collector previews.',
                'image_url' => '/images/scaleverse/rental_miniature.jpg',
                'daily_rate' => 220000,
                'deposit_amount' => 750000,
                'total_units' => 2,
                'is_featured' => true,
            ],
            [
                'category_id' => $cats['miniature-diorama'] ?? null,
                'name' => 'Shibuya Cyberpunk Alley 1/12 Photo Diorama',
                'slug' => 'rental-shibuya-cyberpunk-diorama',
                'sku' => 'RNT-DIO-CYBER',
                'series' => 'ScaleVerse Photo Studio',
                'scale' => '1/12',
                'description' => 'Modular 1/12 photo diorama with dual-zone RGB neon signage, wet asphalt textures, and removable walls for action figure shoots.',
                'image_url' => '/images/scaleverse/diorama_package.jpg',
                'daily_rate' => 110000,
                'deposit_amount' => 250000,
                'total_units' => 3,
                'is_featured' => true,
            ],
            [
                'category_id' => $cats['scale-figures'] ?? null,
                'name' => 'Son Goku Ultra Instinct 1/6 Diorama Resin',
                'slug' => 'rental-goku-ui-1-6-resin',
                'sku' => 'RNT-GOKU-1-6',
                'series' => 'Dragon Ball Super',
                'scale' => '1/6',
                'description' => 'Heavyweight resin display statue with illuminated Tournament of Power rock base for event booths and content creators.',
                'image_url' => '/images/scaleverse/figure_goku.jpg',
                'daily_rate' => 150000,
                'deposit_amount' => 400000,
                'total_units' => 2,
                'is_featured' => false,
            ],
        ];

        foreach ($items as $item) {
            $item['is_active'] = true;
            RentalItem::updateOrCreate(['slug' => $item['slug']], $item);
        }
    }
}
