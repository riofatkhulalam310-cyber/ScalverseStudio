<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->string('customer_name', 255)->nullable()->after('user_id');
            $table->string('customer_email', 255)->nullable()->after('customer_name');
            $table->string('customer_phone', 30)->nullable()->after('customer_email');
            $table->text('shipping_address')->nullable()->after('customer_phone');
            $table->string('shipping_city', 100)->nullable()->after('shipping_address');
            $table->string('shipping_province', 100)->nullable()->after('shipping_city');
            $table->string('shipping_postal_code', 20)->nullable()->after('shipping_province');
            $table->string('payment_method', 60)->default('bank_transfer')->after('shipping_postal_code');
            $table->decimal('subtotal', 14, 2)->default(0)->after('payment_method');
            $table->decimal('shipping_cost', 14, 2)->default(0)->after('subtotal');
            $table->text('notes')->nullable()->after('status');
        });

        Schema::table('order_items', function (Blueprint $table) {
            $table->string('item_type', 20)->default('product')->after('order_id');
            $table->foreignId('package_id')->nullable()->after('product_id')->constrained('packages')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('order_items', function (Blueprint $table) {
            $table->dropConstrainedForeignId('package_id');
            $table->dropColumn('item_type');
        });

        Schema::table('orders', function (Blueprint $table) {
            $table->dropColumn([
                'customer_name',
                'customer_email',
                'customer_phone',
                'shipping_address',
                'shipping_city',
                'shipping_province',
                'shipping_postal_code',
                'payment_method',
                'subtotal',
                'shipping_cost',
                'notes',
            ]);
        });
    }
};
