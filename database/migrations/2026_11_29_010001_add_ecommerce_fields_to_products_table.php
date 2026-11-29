<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('products', function (Blueprint $table) {
            $table->decimal('compare_at_price', 14, 2)->nullable()->after('price');
            $table->string('product_type', 50)->default('anime_figure')->index()->after('scale');
            $table->unsignedInteger('sales_count')->default(0)->index()->after('stock');
        });
    }

    public function down(): void
    {
        Schema::table('products', function (Blueprint $table) {
            $table->dropColumn(['compare_at_price', 'product_type', 'sales_count']);
        });
    }
};
