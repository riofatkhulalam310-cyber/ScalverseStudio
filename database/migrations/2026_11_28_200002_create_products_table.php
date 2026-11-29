<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('products', function (Blueprint $table) {
            $table->id();
            $table->foreignId('category_id')->constrained('categories')->restrictOnDelete();
            $table->string('name', 255)->index();
            $table->string('slug', 255)->unique();
            $table->string('sku', 80)->unique();
            $table->string('series', 150)->nullable();
            $table->string('manufacturer', 150)->nullable();
            $table->string('scale', 50)->nullable();
            $table->text('description')->nullable();
            $table->decimal('price', 14, 2);
            $table->unsignedInteger('stock')->default(0)->index();
            $table->unsignedInteger('low_stock_threshold')->default(5);
            $table->boolean('is_featured')->default(false)->index();
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('products');
    }
};
