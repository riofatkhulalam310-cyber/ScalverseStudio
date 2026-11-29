<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('rental_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('category_id')->nullable()->constrained('categories')->nullOnDelete();
            $table->string('name', 255);
            $table->string('slug', 255)->unique();
            $table->string('sku', 80)->unique();
            $table->string('series', 150)->nullable();
            $table->string('scale', 50)->nullable();
            $table->text('description')->nullable();
            $table->string('image_url', 500)->nullable();
            $table->decimal('daily_rate', 14, 2);
            $table->decimal('deposit_amount', 14, 2)->default(0);
            $table->unsignedInteger('total_units')->default(1);
            $table->boolean('is_featured')->default(false)->index();
            $table->boolean('is_active')->default(true)->index();
            $table->timestamps();
        });

        Schema::create('rental_bookings', function (Blueprint $table) {
            $table->id();
            $table->string('booking_number', 50)->unique();
            $table->foreignId('user_id')->constrained('users')->restrictOnDelete();
            $table->foreignId('rental_item_id')->constrained('rental_items')->restrictOnDelete();
            $table->unsignedInteger('quantity')->default(1);
            $table->date('start_date');
            $table->date('end_date');
            $table->unsignedInteger('duration_days');
            $table->decimal('daily_rate', 14, 2);
            $table->decimal('deposit_amount', 14, 2)->default(0);
            $table->decimal('total_cost', 14, 2);
            $table->string('status', 20)->default('pending')->index();
            $table->string('customer_name', 255);
            $table->string('customer_phone', 30);
            $table->text('shipping_address');
            $table->text('notes')->nullable();
            $table->text('admin_notes')->nullable();
            $table->timestamp('confirmed_at')->nullable();
            $table->timestamp('returned_at')->nullable();
            $table->timestamps();

            $table->index(['rental_item_id', 'status', 'start_date', 'end_date'], 'rental_bookings_avail_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('rental_bookings');
        Schema::dropIfExists('rental_items');
    }
};
