<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\Product;
use App\Models\ProductImage;
use Illuminate\Database\Seeder;

class ProductSeeder extends Seeder
{
    public function run(): void
    {
        $categories = [
            ['name' => 'Scale Figures', 'slug' => 'scale-figures', 'description' => '1/4, 1/7, and 1/8 high-detail painted statue figures.'],
            ['name' => 'Action Figures', 'slug' => 'action-figures', 'description' => 'Fully articulated poseable anime & mecha figures.'],
            ['name' => 'Nendoroid', 'slug' => 'nendoroid', 'description' => 'Chibi-style collectibles with interchangeable faceplates & parts.'],
            ['name' => 'Diecast', 'slug' => 'diecast', 'description' => 'Precision alloy vehicles, mecha frames, and scale diecast models.'],
            ['name' => 'Miniature Diorama', 'slug' => 'miniature-diorama', 'description' => 'Handcrafted dark-lit miniature environments and display scenes.'],
            ['name' => 'Custom Miniature', 'slug' => 'custom-miniature', 'description' => 'Bespoke resin-printed and hand-painted studio collectibles.'],
            ['name' => 'Merchandise', 'slug' => 'merchandise', 'description' => 'Official acrylic stands, keychains, and collector accessories.'],
        ];

        foreach ($categories as $catData) {
            Category::updateOrCreate(['slug' => $catData['slug']], $catData + ['is_active' => true]);
        }

        $cats = Category::pluck('id', 'slug');

        $products = [
            [
                'category_id' => $cats['scale-figures'],
                'name' => 'Itachi Uchiha — Akatsuki Ver. 1/7 Scale',
                'slug' => 'itachi-uchiha-akatsuki-ver-1-7',
                'sku' => 'SVS-ITACHI-1-7',
                'series' => 'Naruto Shippuden',
                'manufacturer' => 'ScaleVerse Premier',
                'scale' => '1/7',
                'product_type' => 'anime_figure',
                'description' => 'Collector-grade 1/7 scale statue of Itachi Uchiha in his flowing Akatsuki cloak atop a weathered stone pillar with crow swarm accents.',
                'price' => 850000,
                'compare_at_price' => 1000000,
                'stock' => 12,
                'sales_count' => 148,
                'is_featured' => true,
                'image' => '/images/scaleverse/figure_itachi.jpg',
            ],
            [
                'category_id' => $cats['scale-figures'],
                'name' => 'Uzumaki Naruto — Sage Mode 1/7 Scale',
                'slug' => 'uzumaki-naruto-sage-mode-1-7',
                'sku' => 'SVS-NARUTO-SAGE',
                'series' => 'Naruto Shippuden',
                'manufacturer' => 'Bandai Spirits',
                'scale' => '1/7',
                'product_type' => 'anime_figure',
                'description' => 'Dynamic Sage Mode Naruto wearing the crimson-and-black haori cloak with scroll and Rasenshuriken energy sculpting.',
                'price' => 900000,
                'compare_at_price' => 1100000,
                'stock' => 16,
                'sales_count' => 132,
                'is_featured' => true,
                'image' => '/images/scaleverse/figure_naruto.jpg',
            ],
            [
                'category_id' => $cats['scale-figures'],
                'name' => 'Monkey D. Luffy — Gear 5 Collectible',
                'slug' => 'monkey-d-luffy-gear-5',
                'sku' => 'SVS-LUFFY-G5',
                'series' => 'One Piece',
                'manufacturer' => 'Megahouse',
                'scale' => '1/8',
                'product_type' => 'anime_figure',
                'description' => 'Iconic Gear 5 Luffy perched amidst swirling white cloud effects with translucent lightning highlights and matte finish.',
                'price' => 950000,
                'compare_at_price' => 1200000,
                'stock' => 9,
                'sales_count' => 189,
                'is_featured' => true,
                'image' => '/images/scaleverse/figure_luffy.jpg',
            ],
            [
                'category_id' => $cats['scale-figures'],
                'name' => 'Son Goku — Ultra Instinct Studio Edition',
                'slug' => 'son-goku-ultra-instinct',
                'sku' => 'SVS-GOKU-UI',
                'series' => 'Dragon Ball Super',
                'manufacturer' => 'Bandai Spirits',
                'scale' => '1/7',
                'product_type' => 'anime_figure',
                'description' => 'Ultra Instinct Goku sculpted with silver-sheen hair, battle-worn gi, and translucent aura ring base.',
                'price' => 1100000,
                'compare_at_price' => 1400000,
                'stock' => 7,
                'sales_count' => 164,
                'is_featured' => true,
                'image' => '/images/scaleverse/figure_goku.jpg',
            ],
            [
                'category_id' => $cats['scale-figures'],
                'name' => 'Rem — Re:Zero Starting Life in Another World 1/7 Scale',
                'slug' => 'rem-rezero-1-7-scale',
                'sku' => 'GSC-REM-1-7',
                'series' => 'Re:Zero − Starting Life in Another World',
                'manufacturer' => 'Good Smile Company',
                'scale' => '1/7',
                'product_type' => 'anime_figure',
                'description' => 'A breathtaking 1/7 scale painted figure of Rem in her iconic maid outfit, standing approximately 23 cm tall.',
                'price' => 1850000,
                'compare_at_price' => 2100000,
                'stock' => 15,
                'sales_count' => 74,
                'is_featured' => false,
                'image' => '/images/scaleverse/diorama_package.jpg',
            ],
            [
                'category_id' => $cats['scale-figures'],
                'name' => 'Makima — Chainsaw Man 1/7 Scale Figure',
                'slug' => 'makima-chainsaw-man-1-7-scale',
                'sku' => 'GSC-MAKIMA-1-7',
                'series' => 'Chainsaw Man',
                'manufacturer' => 'Good Smile Company',
                'scale' => '1/7',
                'product_type' => 'anime_figure',
                'description' => 'Control Devil in her signature business attire with detailed ringed eyes and flowing auburn hair.',
                'price' => 2150000,
                'compare_at_price' => null,
                'stock' => 8,
                'sales_count' => 91,
                'is_featured' => false,
                'image' => '/images/scaleverse/community_promo.jpg',
            ],
            [
                'category_id' => $cats['nendoroid'],
                'name' => 'Levi Ackerman — Attack on Titan Nendoroid',
                'slug' => 'levi-attack-on-titan-nendoroid',
                'sku' => 'GSC-LEVI-NENDO',
                'series' => 'Attack on Titan',
                'manufacturer' => 'Good Smile Company',
                'scale' => 'Non-scale (Nendoroid)',
                'product_type' => 'miniature_toy',
                'description' => "Humanity's Strongest Soldier in Nendoroid form with dual blades and cloak parts.",
                'price' => 750000,
                'compare_at_price' => 840000,
                'stock' => 30,
                'sales_count' => 112,
                'is_featured' => false,
                'image' => '/images/scaleverse/rental_miniature.jpg',
            ],
            [
                'category_id' => $cats['nendoroid'],
                'name' => 'Zero Two — Darling in the FranXX Nendoroid',
                'slug' => 'zero-two-darling-nendoroid',
                'sku' => 'GSC-02-NENDO',
                'series' => 'Darling in the FranXX',
                'manufacturer' => 'Good Smile Company',
                'scale' => 'Non-scale (Nendoroid)',
                'product_type' => 'miniature_toy',
                'description' => 'Zero Two in her iconic pilot suit with 3 faceplates and diorama stand.',
                'price' => 720000,
                'compare_at_price' => null,
                'stock' => 4,
                'low_stock_threshold' => 5,
                'sales_count' => 85,
                'is_featured' => false,
                'image' => '/images/scaleverse/diorama_package.jpg',
            ],
            [
                'category_id' => $cats['action-figures'],
                'name' => 'Gojo Satoru — Jujutsu Kaisen SH Figuarts',
                'slug' => 'gojo-jujutsu-kaisen-sh-figuarts',
                'sku' => 'BAN-GOJO-SHF',
                'series' => 'Jujutsu Kaisen',
                'manufacturer' => 'Bandai Spirits',
                'scale' => '1/12',
                'product_type' => 'action_figure',
                'description' => 'Fully articulated Gojo Satoru with Infinity effect parts and interchangeable head sculpts.',
                'price' => 980000,
                'compare_at_price' => 1120000,
                'stock' => 12,
                'sales_count' => 120,
                'is_featured' => false,
                'image' => '/images/scaleverse/hero_anime_banner.jpg',
            ],
            [
                'category_id' => $cats['diecast'],
                'name' => 'RX-78-2 Gundam — Chogokin Alloy Diecast 1/100',
                'slug' => 'rx-78-2-chogokin-diecast',
                'sku' => 'SVS-DIECAST-RX78',
                'series' => 'Mobile Suit Gundam',
                'manufacturer' => 'Bandai Tamashii Nations',
                'scale' => '1/100',
                'product_type' => 'diecast',
                'description' => 'Heavyweight diecast internal frame with LED visor illumination and metallic titanium weathering.',
                'price' => 2450000,
                'compare_at_price' => 2750000,
                'stock' => 6,
                'sales_count' => 53,
                'is_featured' => false,
                'image' => '/images/scaleverse/rental_miniature.jpg',
            ],
            [
                'category_id' => $cats['miniature-diorama'],
                'name' => 'Crimson Shrine Torii — 1/7 LED Display Diorama',
                'slug' => 'crimson-shrine-torii-diorama',
                'sku' => 'SVS-DIO-TORII',
                'series' => 'ScaleVerse Environments',
                'manufacturer' => 'ScaleVerse Studio',
                'scale' => '1/7',
                'product_type' => 'diorama',
                'description' => 'Hand-weathered stone shrine steps, crimson Torii gate, and warm USB-C lantern LEDs built for 1/7 anime figures.',
                'price' => 680000,
                'compare_at_price' => 790000,
                'stock' => 10,
                'sales_count' => 67,
                'is_featured' => false,
                'image' => '/images/scaleverse/diorama_package.jpg',
            ],
            [
                'category_id' => $cats['custom-miniature'],
                'name' => 'Bespoke Resin Bust — Custom Painted Edition',
                'slug' => 'bespoke-resin-bust-custom',
                'sku' => 'SVS-CUST-BUST',
                'series' => 'ScaleVerse Custom Lab',
                'manufacturer' => 'ScaleVerse Studio',
                'scale' => '1/6',
                'product_type' => 'custom_miniature',
                'description' => '8K resin-printed character bust finished by hand with studio acrylic shading and obsidian plaque.',
                'price' => 1350000,
                'compare_at_price' => null,
                'stock' => 5,
                'sales_count' => 39,
                'is_featured' => false,
                'image' => '/images/scaleverse/community_promo.jpg',
            ],
        ];

        foreach ($products as $item) {
            $image = $item['image'];
            unset($item['image']);
            $item['low_stock_threshold'] = $item['low_stock_threshold'] ?? 5;
            $item['is_active'] = true;

            $product = Product::updateOrCreate(['slug' => $item['slug']], $item);

            // Replace any legacy random picsum URLs with consistent studio assets
            ProductImage::where('product_id', $product->id)
                ->where('image_url', 'like', '%picsum.photos%')
                ->delete();

            if ($product->images()->count() === 0) {
                ProductImage::create([
                    'product_id' => $product->id,
                    'image_url' => $image,
                    'is_primary' => true,
                    'sort_order' => 0,
                ]);
            }
        }
    }
}
