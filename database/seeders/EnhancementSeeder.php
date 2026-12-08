<?php

namespace Database\Seeders;

use App\Models\Coupon;
use App\Models\Product;
use App\Models\ProductReview;
use App\Models\Role;
use App\Models\User;
use Illuminate\Database\Seeder;

class EnhancementSeeder extends Seeder
{
    public function run(): void
    {
        $coupons = [
            [
                'code' => 'SCALEVERSENEW',
                'title' => 'Diskon 10% Kolektor Baru (Maks. Rp 150.000)',
                'discount_type' => 'percent',
                'discount_value' => 10,
                'min_order_amount' => 300000,
                'max_discount_amount' => 150000,
                'usage_limit' => 500,
                'is_active' => true,
            ],
            [
                'code' => 'DIORAMA50',
                'title' => 'Potongan Rp 50.000 Min. Belanja Rp 500.000',
                'discount_type' => 'fixed',
                'discount_value' => 50000,
                'min_order_amount' => 500000,
                'max_discount_amount' => null,
                'usage_limit' => 300,
                'is_active' => true,
            ],
            [
                'code' => 'COLLECTOR100',
                'title' => 'Potongan Rp 100.000 Min. Belanja Rp 1.000.000',
                'discount_type' => 'fixed',
                'discount_value' => 100000,
                'min_order_amount' => 1000000,
                'max_discount_amount' => null,
                'usage_limit' => 200,
                'is_active' => true,
            ],
        ];

        foreach ($coupons as $c) {
            Coupon::updateOrCreate(['code' => $c['code']], $c);
        }

        $customer = User::whereHas('role', fn ($q) => $q->where('name', Role::CUSTOMER))->first()
            ?? User::first();

        if (! $customer) {
            return;
        }

        $reviewsBySlug = [
            'itachi-uchiha-akatsuki-ver-1-7' => [
                ['reviewer_name' => 'Raka Pratama', 'rating' => 5, 'comment' => 'Cat jubah Akatsuki rapi banget, detail gagak & batu pilarnya tajam. Packing double box super aman!', 'is_verified_purchase' => true],
                ['reviewer_name' => 'Nadia Putri', 'rating' => 5, 'comment' => 'Skala 1/7 proporsinya mantap buat pajangan studio foto.', 'is_verified_purchase' => true],
            ],
            'uzumaki-naruto-sage-mode-1-7' => [
                ['reviewer_name' => 'Dimas Ardi', 'rating' => 5, 'comment' => 'Efek Rasenshuriken tembus cahayanya keren pas kena lampu lemari display.', 'is_verified_purchase' => true],
            ],
            'monkey-d-luffy-gear-5' => [
                ['reviewer_name' => 'Kenji Wijaya', 'rating' => 5, 'comment' => 'Pose Gear 5 ikonik, finishing matte-nya halus tanpa cacat.', 'is_verified_purchase' => true],
            ],
            'son-goku-ultra-instinct' => [
                ['reviewer_name' => 'Fajar Nugroho', 'rating' => 4, 'comment' => 'Aura ring base-nya kokoh, pengiriman cepat sampai tujuan.', 'is_verified_purchase' => true],
            ],
        ];

        foreach ($reviewsBySlug as $slug => $entries) {
            $product = Product::where('slug', $slug)->first();
            if (! $product) {
                continue;
            }
            foreach ($entries as $entry) {
                ProductReview::firstOrCreate(
                    [
                        'product_id' => $product->id,
                        'reviewer_name' => $entry['reviewer_name'],
                    ],
                    $entry + ['user_id' => $customer->id],
                );
            }
        }
    }
}
