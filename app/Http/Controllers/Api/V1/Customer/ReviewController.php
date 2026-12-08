<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Product;
use App\Models\ProductReview;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ReviewController extends Controller
{
    public function index(string $slug): JsonResponse
    {
        $product = Product::where('slug', $slug)->where('is_active', true)->firstOrFail();

        $reviews = ProductReview::where('product_id', $product->id)
            ->latest()
            ->limit(50)
            ->get();

        $count = $reviews->count();
        $average = $count > 0 ? round((float) $reviews->avg('rating'), 1) : 0.0;

        return response()->json([
            'success' => true,
            'data' => [
                'average_rating' => $average,
                'total_reviews' => $count,
                'reviews' => $reviews->map(fn (ProductReview $r) => [
                    'id' => $r->id,
                    'reviewer_name' => $r->reviewer_name,
                    'rating' => (int) $r->rating,
                    'comment' => $r->comment,
                    'is_verified_purchase' => (bool) $r->is_verified_purchase,
                    'created_at' => $r->created_at?->toIso8601String(),
                ]),
            ],
        ]);
    }

    public function store(Request $request, Product $product): JsonResponse
    {
        $validated = $request->validate([
            'rating' => ['required', 'integer', 'min:1', 'max:5'],
            'comment' => ['nullable', 'string', 'max:1000'],
        ]);

        $user = $request->user();
        $verified = Order::where('user_id', $user->id)
            ->where('status', '!=', Order::STATUS_CANCELLED)
            ->whereHas('items', fn ($q) => $q->where('product_id', $product->id))
            ->exists();

        $review = ProductReview::create([
            'product_id' => $product->id,
            'user_id' => $user->id,
            'reviewer_name' => $user->name,
            'rating' => (int) $validated['rating'],
            'comment' => $validated['comment'] ?? null,
            'is_verified_purchase' => $verified,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Ulasan berhasil dikirim.',
            'data' => [
                'id' => $review->id,
                'reviewer_name' => $review->reviewer_name,
                'rating' => (int) $review->rating,
                'comment' => $review->comment,
                'is_verified_purchase' => (bool) $review->is_verified_purchase,
                'created_at' => $review->created_at?->toIso8601String(),
            ],
        ], 201);
    }
}
