<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\Admin\SaveProductRequest;
use App\Http\Resources\ProductResource;
use App\Models\CartItem;
use App\Models\Product;
use App\Models\ProductImage;
use App\Services\ActivityLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class ProductController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Product::with(['images', 'category']);

        if ($request->filled('search')) {
            $term = '%'.$request->string('search')->trim()->toString().'%';
            $query->where(fn ($q) => $q->where('name', 'like', $term)
                ->orWhere('sku', 'like', $term)
                ->orWhere('series', 'like', $term));
        }

        if ($request->filled('category_id')) {
            $query->where('category_id', $request->integer('category_id'));
        }

        if ($request->boolean('low_stock')) {
            $query->whereColumn('stock', '<=', 'low_stock_threshold');
        }

        $products = $query->latest()->paginate(max(1, min(100, $request->integer('per_page', 20))));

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

    public function store(SaveProductRequest $request): JsonResponse
    {
        $data = $request->validated();
        $primaryUrl = $data['image_url'] ?? null;
        $gallery = $data['gallery_urls'] ?? [];
        unset($data['image_url'], $data['gallery_urls']);

        $product = DB::transaction(function () use ($data, $primaryUrl, $gallery, $request) {
            $product = Product::create($data + ['slug' => $this->uniqueSlug($data['name'])]);
            $this->syncImages($product, $primaryUrl, $gallery);

            ActivityLogger::log(
                $request->user(),
                'create_product',
                Product::class,
                $product->id,
                "{$request->user()->name} created product {$product->name} ({$product->sku}).",
                null,
                ['stock' => $product->stock, 'price' => $product->price],
                $request,
            );

            return $product->load(['images', 'category']);
        });

        return response()->json([
            'success' => true,
            'message' => 'Product created.',
            'data' => new ProductResource($product),
        ], 201);
    }

    public function show(Product $product): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => new ProductResource($product->load(['images', 'category'])),
        ]);
    }

    public function update(SaveProductRequest $request, Product $product): JsonResponse
    {
        $data = $request->validated();
        $hasImageInput = array_key_exists('image_url', $data) || array_key_exists('gallery_urls', $data);
        $primaryUrl = $data['image_url'] ?? null;
        $gallery = $data['gallery_urls'] ?? [];
        unset($data['image_url'], $data['gallery_urls']);

        $oldValues = ['price' => (float) $product->price, 'stock' => $product->stock];

        DB::transaction(function () use ($product, $data, $hasImageInput, $primaryUrl, $gallery, $oldValues, $request) {
            if ($data['name'] !== $product->name) {
                $data['slug'] = $this->uniqueSlug($data['name'], $product->id);
            }
            $product->update($data);

            if ($hasImageInput && ($primaryUrl || ! empty($gallery))) {
                $this->syncImages($product, $primaryUrl, $gallery);
            }

            ActivityLogger::log(
                $request->user(),
                'update_product',
                Product::class,
                $product->id,
                "{$request->user()->name} updated product {$product->name}.",
                $oldValues,
                ['price' => (float) $product->price, 'stock' => $product->stock],
                $request,
            );
        });

        return response()->json([
            'success' => true,
            'message' => 'Product updated.',
            'data' => new ProductResource($product->fresh(['images', 'category'])),
        ]);
    }

    public function updateStock(Request $request, Product $product): JsonResponse
    {
        $validated = $request->validate([
            'stock' => ['required', 'integer', 'min:0'],
        ]);

        $oldStock = $product->stock;
        $product->update(['stock' => $validated['stock']]);

        ActivityLogger::log(
            $request->user(),
            'update_product_stock',
            Product::class,
            $product->id,
            "{$request->user()->name} updated stock for {$product->name} from {$oldStock} to {$product->stock}.",
            ['stock' => $oldStock],
            ['stock' => $product->stock],
            $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Stock updated.',
            'data' => new ProductResource($product->fresh(['images', 'category'])),
        ]);
    }

    public function destroy(Request $request, Product $product): JsonResponse
    {
        if (CartItem::where('product_id', $product->id)->exists()) {
            throw ValidationException::withMessages([
                'product' => ['Product is currently in customer carts. Set is_active to false instead of deleting.'],
            ]);
        }

        $name = $product->name;
        $id = $product->id;
        $product->delete();

        ActivityLogger::log(
            $request->user(),
            'delete_product',
            Product::class,
            $id,
            "{$request->user()->name} deleted product {$name}.",
            request: $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Product deleted.',
        ]);
    }

    private function syncImages(Product $product, ?string $primaryUrl, array $gallery): void
    {
        $product->images()->delete();
        $order = 0;

        if ($primaryUrl) {
            ProductImage::create([
                'product_id' => $product->id,
                'image_url' => $primaryUrl,
                'is_primary' => true,
                'sort_order' => $order++,
            ]);
        }

        foreach ($gallery as $url) {
            if ($url && $url !== $primaryUrl) {
                ProductImage::create([
                    'product_id' => $product->id,
                    'image_url' => $url,
                    'is_primary' => $order === 0,
                    'sort_order' => $order++,
                ]);
            }
        }
    }

    private function uniqueSlug(string $name, ?int $ignoreId = null): string
    {
        $base = Str::slug($name) ?: 'product';
        $slug = $base;
        $suffix = 2;
        while (Product::where('slug', $slug)->when($ignoreId, fn ($q) => $q->whereKeyNot($ignoreId))->exists()) {
            $slug = $base.'-'.$suffix++;
        }

        return $slug;
    }
}
