<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Models\Cart;
use App\Models\CartItem;
use App\Models\CartPackageItem;
use App\Models\Package;
use App\Models\Product;
use App\Services\RecommendationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class CartController extends Controller
{
    public function show(Request $request): JsonResponse
    {
        $cart = $this->getOrCreateActiveCart($request->user()->id);

        return response()->json([
            'success' => true,
            'data' => $this->formatCart($cart),
        ]);
    }

    public function addProduct(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'product_id' => ['required', 'integer', 'exists:products,id'],
            'quantity' => ['required', 'integer', 'min:1', 'max:99'],
        ]);

        $product = Product::where('is_active', true)->findOrFail($validated['product_id']);
        $cart = $this->getOrCreateActiveCart($request->user()->id);

        $existing = CartItem::where('cart_id', $cart->id)
            ->where('product_id', $product->id)
            ->first();

        $newQty = ($existing?->quantity ?? 0) + $validated['quantity'];
        if ($newQty > $product->stock) {
            throw ValidationException::withMessages([
                'quantity' => ["Requested quantity exceeds available stock ({$product->stock} remaining)."],
            ]);
        }

        if ($existing) {
            $existing->update([
                'quantity' => $newQty,
                'unit_price' => $product->price,
            ]);
        } else {
            CartItem::create([
                'cart_id' => $cart->id,
                'product_id' => $product->id,
                'quantity' => $newQty,
                'unit_price' => $product->price,
            ]);
        }

        $cart->touch();

        app(RecommendationService::class)->track([
            'event_type' => 'cart',
            'product_id' => $product->id,
            'category_id' => $product->category_id,
            'session_id' => $request->input('session_id') ?? $request->header('X-Device-Id'),
        ], $request->user());

        return response()->json([
            'success' => true,
            'message' => 'Product added to cart.',
            'data' => $this->formatCart($cart->fresh()),
        ], 201);
    }

    public function updateProduct(Request $request, CartItem $cartItem): JsonResponse
    {
        $cart = $this->getOrCreateActiveCart($request->user()->id);
        if ($cartItem->cart_id !== $cart->id) {
            abort(403, 'Unauthorized cart item access.');
        }

        $validated = $request->validate([
            'quantity' => ['required', 'integer', 'min:1', 'max:99'],
        ]);

        $product = $cartItem->product;
        if (! $product || ! $product->is_active || $validated['quantity'] > $product->stock) {
            $avail = $product?->stock ?? 0;
            throw ValidationException::withMessages([
                'quantity' => ["Only {$avail} units available in stock."],
            ]);
        }

        $cartItem->update([
            'quantity' => $validated['quantity'],
            'unit_price' => $product->price,
        ]);
        $cart->touch();

        return response()->json([
            'success' => true,
            'message' => 'Cart item updated.',
            'data' => $this->formatCart($cart->fresh()),
        ]);
    }

    public function removeProduct(Request $request, CartItem $cartItem): JsonResponse
    {
        $cart = $this->getOrCreateActiveCart($request->user()->id);
        if ($cartItem->cart_id !== $cart->id) {
            abort(403, 'Unauthorized cart item access.');
        }

        $cartItem->delete();
        $cart->touch();

        return response()->json([
            'success' => true,
            'message' => 'Item removed from cart.',
            'data' => $this->formatCart($cart->fresh()),
        ]);
    }

    public function addPackage(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'package_id' => ['required', 'integer', 'exists:packages,id'],
            'quantity' => ['required', 'integer', 'min:1', 'max:99'],
        ]);

        $package = Package::where('is_active', true)->findOrFail($validated['package_id']);
        $cart = $this->getOrCreateActiveCart($request->user()->id);

        $existing = CartPackageItem::where('cart_id', $cart->id)
            ->where('package_id', $package->id)
            ->first();

        $newQty = ($existing?->quantity ?? 0) + $validated['quantity'];
        if ($newQty > $package->stock) {
            throw ValidationException::withMessages([
                'quantity' => ["Requested quantity exceeds available package stock ({$package->stock} remaining)."],
            ]);
        }

        if ($existing) {
            $existing->update([
                'quantity' => $newQty,
                'unit_price' => $package->price,
            ]);
        } else {
            CartPackageItem::create([
                'cart_id' => $cart->id,
                'package_id' => $package->id,
                'quantity' => $newQty,
                'unit_price' => $package->price,
            ]);
        }

        $cart->touch();

        return response()->json([
            'success' => true,
            'message' => 'Package added to cart.',
            'data' => $this->formatCart($cart->fresh()),
        ], 201);
    }

    public function updatePackage(Request $request, CartPackageItem $cartPackageItem): JsonResponse
    {
        $cart = $this->getOrCreateActiveCart($request->user()->id);
        if ($cartPackageItem->cart_id !== $cart->id) {
            abort(403, 'Unauthorized cart package access.');
        }

        $validated = $request->validate([
            'quantity' => ['required', 'integer', 'min:1', 'max:99'],
        ]);

        $package = $cartPackageItem->package;
        if (! $package || ! $package->is_active || $validated['quantity'] > $package->stock) {
            $avail = $package?->stock ?? 0;
            throw ValidationException::withMessages([
                'quantity' => ["Only {$avail} package units available."],
            ]);
        }

        $cartPackageItem->update([
            'quantity' => $validated['quantity'],
            'unit_price' => $package->price,
        ]);
        $cart->touch();

        return response()->json([
            'success' => true,
            'message' => 'Package quantity updated.',
            'data' => $this->formatCart($cart->fresh()),
        ]);
    }

    public function removePackage(Request $request, CartPackageItem $cartPackageItem): JsonResponse
    {
        $cart = $this->getOrCreateActiveCart($request->user()->id);
        if ($cartPackageItem->cart_id !== $cart->id) {
            abort(403, 'Unauthorized cart package access.');
        }

        $cartPackageItem->delete();
        $cart->touch();

        return response()->json([
            'success' => true,
            'message' => 'Package removed from cart.',
            'data' => $this->formatCart($cart->fresh()),
        ]);
    }

    private function getOrCreateActiveCart(int $userId): Cart
    {
        return Cart::firstOrCreate(
            ['user_id' => $userId, 'status' => 'active'],
        );
    }

    private function formatCart(Cart $cart): array
    {
        $cart->load(['items.product.images', 'packageItems.package']);

        $productLines = $cart->items->map(function (CartItem $item) {
            $product = $item->product;
            $price = (float) ($product?->price ?? $item->unit_price);
            $primaryImg = $product?->images->where('is_primary', true)->first()?->image_url
                ?? $product?->images->first()?->image_url;

            return [
                'id' => $item->id,
                'item_type' => 'product',
                'ref_id' => $item->product_id,
                'slug' => $product?->slug,
                'name' => $product?->name ?? 'Product',
                'sku' => $product?->sku ?? '',
                'image_url' => $primaryImg,
                'unit_price' => $price,
                'quantity' => (int) $item->quantity,
                'subtotal' => round($price * $item->quantity, 2),
                'available_stock' => (int) ($product?->stock ?? 0),
            ];
        });

        $packageLines = $cart->packageItems->map(function (CartPackageItem $item) {
            $pkg = $item->package;
            $price = (float) ($pkg?->price ?? $item->unit_price);

            return [
                'id' => $item->id,
                'item_type' => 'package',
                'ref_id' => $item->package_id,
                'slug' => $pkg?->slug,
                'name' => $pkg?->name ?? 'Package',
                'sku' => $pkg?->sku ?? '',
                'image_url' => $pkg?->image_url,
                'unit_price' => $price,
                'quantity' => (int) $item->quantity,
                'subtotal' => round($price * $item->quantity, 2),
                'available_stock' => (int) ($pkg?->stock ?? 0),
                'availability_status' => $pkg?->availability_status ?? 'ready_stock',
            ];
        });

        $items = $productLines->concat($packageLines)->values();
        $subtotal = round((float) $items->sum('subtotal'), 2);

        return [
            'cart_id' => $cart->id,
            'status' => $cart->status,
            'items' => $items,
            'item_count' => (int) $items->sum('quantity'),
            'subtotal' => $subtotal,
            'total' => $subtotal,
        ];
    }
}
