<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\CategoryResource;
use App\Http\Resources\PackageResource;
use App\Http\Resources\ProductResource;
use App\Http\Resources\RentalItemResource;
use App\Models\Category;
use App\Models\Package;
use App\Models\Product;
use App\Models\RentalItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CatalogController extends Controller
{
    public function home(): JsonResponse
    {
        $featuredProducts = Product::with(['images', 'category'])
            ->where('is_active', true)
            ->where('is_featured', true)
            ->latest()
            ->limit(8)
            ->get();

        $newArrivals = Product::with(['images', 'category'])
            ->where('is_active', true)
            ->latest()
            ->limit(8)
            ->get();

        $popularProducts = Product::with(['images', 'category'])
            ->where('is_active', true)
            ->orderByDesc('sales_count')
            ->latest()
            ->limit(8)
            ->get();

        $categories = Category::withCount(['products' => fn ($q) => $q->where('is_active', true)])
            ->where('is_active', true)
            ->orderBy('name')
            ->get();

        $featuredRentals = RentalItem::with('category')
            ->where('is_active', true)
            ->orderByDesc('is_featured')
            ->latest()
            ->limit(6)
            ->get();

        $featuredPackages = Package::with(['category', 'components'])
            ->where('is_active', true)
            ->orderByDesc('is_featured')
            ->latest()
            ->limit(6)
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'featured_products' => ProductResource::collection($featuredProducts),
                'new_arrivals' => ProductResource::collection($newArrivals),
                'popular_products' => ProductResource::collection($popularProducts),
                'categories' => CategoryResource::collection($categories),
                'featured_rentals' => RentalItemResource::collection($featuredRentals),
                'featured_packages' => PackageResource::collection($featuredPackages),
                'stats' => [
                    'total_products' => Product::where('is_active', true)->count(),
                    'total_categories' => Category::where('is_active', true)->count(),
                    'total_rentals' => RentalItem::where('is_active', true)->count(),
                    'total_packages' => Package::where('is_active', true)->count(),
                ],
            ],
        ]);
    }

    public function categories(): JsonResponse
    {
        $categories = Category::withCount(['products' => fn ($q) => $q->where('is_active', true)])
            ->where('is_active', true)
            ->orderBy('name')
            ->get();

        return response()->json([
            'success' => true,
            'data' => CategoryResource::collection($categories),
        ]);
    }

    public function products(Request $request): JsonResponse
    {
        $query = Product::with(['images', 'category'])
            ->where('is_active', true);

        if ($request->filled('search')) {
            $term = '%'.$request->string('search')->trim()->toString().'%';
            $query->where(function ($q) use ($term) {
                $q->where('name', 'like', $term)
                    ->orWhere('series', 'like', $term)
                    ->orWhere('manufacturer', 'like', $term)
                    ->orWhere('sku', 'like', $term);
            });
        }

        if ($request->filled('category')) {
            $query->whereHas('category', fn ($q) => $q->where('slug', $request->input('category')));
        }

        if ($request->filled('scale')) {
            $query->where('scale', $request->input('scale'));
        }

        if ($request->filled('product_type')) {
            $query->where('product_type', $request->input('product_type'));
        }

        if ($request->boolean('in_stock')) {
            $query->where('stock', '>', 0);
        }

        if ($request->filled('min_price')) {
            $query->where('price', '>=', (float) $request->input('min_price'));
        }

        if ($request->filled('max_price')) {
            $query->where('price', '<=', (float) $request->input('max_price'));
        }

        $sort = $request->input('sort', 'newest');
        match ($sort) {
            'popular' => $query->orderByDesc('sales_count')->latest(),
            'price_asc' => $query->orderBy('price', 'asc'),
            'price_desc' => $query->orderBy('price', 'desc'),
            'name' => $query->orderBy('name', 'asc'),
            default => $query->latest(),
        };

        $products = $query->paginate(
            perPage: max(1, min(50, (int) $request->input('per_page', 12))),
        );

        return response()->json([
            'success' => true,
            'data' => ProductResource::collection($products->items()),
            'meta' => [
                'current_page' => $products->currentPage(),
                'last_page' => $products->lastPage(),
                'per_page' => $products->perPage(),
                'total' => $products->total(),
            ],
        ]);
    }

    public function featured(): JsonResponse
    {
        $products = Product::with(['images', 'category'])
            ->where('is_active', true)
            ->where('is_featured', true)
            ->latest()
            ->limit(10)
            ->get();

        return response()->json([
            'success' => true,
            'data' => ProductResource::collection($products),
        ]);
    }

    public function show(string $slug): JsonResponse
    {
        $product = Product::with(['images', 'category'])
            ->where('is_active', true)
            ->where('slug', $slug)
            ->firstOrFail();

        return response()->json([
            'success' => true,
            'data' => new ProductResource($product),
        ]);
    }
}
