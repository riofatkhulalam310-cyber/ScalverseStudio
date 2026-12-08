<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            if (! Schema::hasColumn('orders', 'payment_proof_image')) {
                $table->longText('payment_proof_image')->nullable()->after('payment_confirmed_at');
            }
            if (! Schema::hasColumn('orders', 'shipping_courier')) {
                $table->string('shipping_courier', 60)->nullable()->after('shipping_postal_code');
            }
            if (! Schema::hasColumn('orders', 'shipping_service')) {
                $table->string('shipping_service', 60)->nullable()->after('shipping_courier');
            }
            if (! Schema::hasColumn('orders', 'tracking_number')) {
                $table->string('tracking_number', 120)->nullable()->after('shipping_service');
            }
            if (! Schema::hasColumn('orders', 'shipped_at')) {
                $table->timestamp('shipped_at')->nullable()->after('tracking_number');
            }
            if (! Schema::hasColumn('orders', 'coupon_code')) {
                $table->string('coupon_code', 50)->nullable()->after('subtotal');
            }
            if (! Schema::hasColumn('orders', 'discount_amount')) {
                $table->decimal('discount_amount', 12, 2)->default(0)->after('coupon_code');
            }
        });

        Schema::table('rental_bookings', function (Blueprint $table) {
            if (! Schema::hasColumn('rental_bookings', 'payment_proof_image')) {
                $table->longText('payment_proof_image')->nullable()->after('payment_confirmed_at');
            }
        });

        if (! Schema::hasTable('coupons')) {
            Schema::create('coupons', function (Blueprint $table) {
                $table->id();
                $table->string('code', 50)->unique();
                $table->string('title');
                $table->string('discount_type', 20)->default('percent'); // percent | fixed
                $table->decimal('discount_value', 12, 2);
                $table->decimal('min_order_amount', 12, 2)->default(0);
                $table->decimal('max_discount_amount', 12, 2)->nullable();
                $table->unsignedInteger('usage_limit')->nullable();
                $table->unsignedInteger('used_count')->default(0);
                $table->boolean('is_active')->default(true);
                $table->timestamp('expires_at')->nullable();
                $table->timestamps();
            });
        }

        if (! Schema::hasTable('product_reviews')) {
            Schema::create('product_reviews', function (Blueprint $table) {
                $table->id();
                $table->foreignId('product_id')->constrained('products')->cascadeOnDelete();
                $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
                $table->string('reviewer_name');
                $table->unsignedTinyInteger('rating');
                $table->text('comment')->nullable();
                $table->boolean('is_verified_purchase')->default(false);
                $table->timestamps();
            });
        }

        if (! Schema::hasTable('app_notifications')) {
            Schema::create('app_notifications', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
                $table->string('type', 50);
                $table->string('title');
                $table->text('message');
                $table->string('reference_type', 50)->nullable();
                $table->unsignedBigInteger('reference_id')->nullable();
                $table->boolean('is_read')->default(false);
                $table->timestamps();
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('app_notifications');
        Schema::dropIfExists('product_reviews');
        Schema::dropIfExists('coupons');

        Schema::table('rental_bookings', function (Blueprint $table) {
            if (Schema::hasColumn('rental_bookings', 'payment_proof_image')) {
                $table->dropColumn('payment_proof_image');
            }
        });

        Schema::table('orders', function (Blueprint $table) {
            foreach (['payment_proof_image', 'shipping_courier', 'shipping_service', 'tracking_number', 'shipped_at', 'coupon_code', 'discount_amount'] as $col) {
                if (Schema::hasColumn('orders', $col)) {
                    $table->dropColumn($col);
                }
            }
        });
    }
};
