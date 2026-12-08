<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('products', function (Blueprint $table) {
            if (! Schema::hasColumn('products', 'sub_category')) {
                $table->string('sub_category', 80)->nullable()->index()->after('category_id');
            }
            if (! Schema::hasColumn('products', 'tags')) {
                $table->json('tags')->nullable()->after('product_type');
            }
        });

        if (! Schema::hasTable('user_interactions')) {
            Schema::create('user_interactions', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
                $table->string('session_id', 100)->nullable()->index();
                $table->foreignId('product_id')->nullable()->constrained()->nullOnDelete();
                $table->foreignId('category_id')->nullable()->constrained()->nullOnDelete();
                $table->string('search_query', 255)->nullable();
                $table->string('event_type', 20)->index();
                $table->timestamp('created_at')->useCurrent()->index();

                $table->index(['user_id', 'created_at']);
                $table->index(['session_id', 'created_at']);
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('user_interactions');

        Schema::table('products', function (Blueprint $table) {
            if (Schema::hasColumn('products', 'tags')) {
                $table->dropColumn('tags');
            }
            if (Schema::hasColumn('products', 'sub_category')) {
                $table->dropColumn('sub_category');
            }
        });
    }
};
