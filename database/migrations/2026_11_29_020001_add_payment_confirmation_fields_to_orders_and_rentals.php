<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->string('payment_reference', 120)->nullable()->after('payment_status');
            $table->timestamp('payment_confirmed_at')->nullable()->after('payment_reference');
        });

        Schema::table('rental_bookings', function (Blueprint $table) {
            $table->string('payment_method', 60)->default('qris')->after('total_cost');
            $table->string('payment_status', 20)->default('pending')->index()->after('payment_method');
            $table->string('payment_reference', 120)->nullable()->after('payment_status');
            $table->timestamp('payment_confirmed_at')->nullable()->after('payment_reference');
        });
    }

    public function down(): void
    {
        Schema::table('rental_bookings', function (Blueprint $table) {
            $table->dropColumn([
                'payment_method',
                'payment_status',
                'payment_reference',
                'payment_confirmed_at',
            ]);
        });

        Schema::table('orders', function (Blueprint $table) {
            $table->dropColumn(['payment_reference', 'payment_confirmed_at']);
        });
    }
};
