<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use App\Models\Wishlist;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WishlistController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $productIds = Wishlist::where('user_id', $request->user()->id)
            ->pluck('product_id')
            ->all();

        $products = Product::with(['images', 'category'])
            ->whereIn('id', $productIds)
            ->where('is_active', true)
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'product_ids' => $productIds,
                'products' => ProductResource::collection($products),
            ],
        ]);
    }

    public function toggle(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'product_id' => ['required', 'integer', 'exists:products,id'],
        ]);

        $userId = $request->user()->id;
        $productId = (int) $validated['product_id'];

        $existing = Wishlist::where('user_id', $userId)
            ->where('product_id', $productId)
            ->first();

        if ($existing) {
            $existing->delete();
            $wishlisted = false;
        } else {
            Wishlist::create([
                'user_id' => $userId,
                'product_id' => $productId,
            ]);
            $wishlisted = true;
        }

        $productIds = Wishlist::where('user_id', $userId)->pluck('product_id')->all();

        return response()->json([
            'success' => true,
            'message' => $wishlisted ? 'Added to wishlist.' : 'Removed from wishlist.',
            'data' => [
                'wishlisted' => $wishlisted,
                'product_ids' => $productIds,
            ],
        ]);
    }
}
