<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Cart;
use App\Services\ActivityLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CartMonitoringController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'search' => 'nullable|string|max:100',
            'status' => 'nullable|in:active,abandoned,checked_out',
            'date' => 'nullable|date',
            'per_page' => 'nullable|integer|min:1|max:100',
        ]);

        $carts = Cart::query()
            ->with(['user:id,name,email', 'items.product:id,name,sku', 'packageItems.package:id,name,sku'])
            ->withCount('items')
            ->when($request->search, fn ($q, $search) => $q->whereHas('user', fn ($u) => $u->where('name', 'like', "%{$search}%")->orWhere('email', 'like', "%{$search}%")))
            ->when($request->status, fn ($q, $status) => $q->where('status', $status))
            ->when($request->date, fn ($q, $date) => $q->whereDate('updated_at', $date))
            ->latest('updated_at')
            ->paginate($request->integer('per_page', 15));

        return response()->json([
            'success' => true,
            'data' => $carts->through(fn (Cart $cart) => $this->data($cart)),
            'meta' => $this->meta($carts),
        ]);
    }

    public function show(Request $request, Cart $cart): JsonResponse
    {
        $cart->load(['user:id,name,email', 'items.product:id,name,sku', 'packageItems.package:id,name,sku']);
        ActivityLogger::log(
            $request->user(),
            'view_cart',
            Cart::class,
            $cart->id,
            "{$request->user()->name} viewed cart #{$cart->id}.",
            request: $request,
        );

        return response()->json(['success' => true, 'data' => $this->data($cart)]);
    }

    private function data(Cart $cart): array
    {
        $productItems = $cart->items->map(fn ($item) => [
            'id' => $item->id,
            'item_type' => 'product',
            'product_id' => $item->product_id,
            'product_name' => $item->product?->name,
            'sku' => $item->product?->sku,
            'quantity' => $item->quantity,
            'unit_price' => (float) $item->unit_price,
            'subtotal' => (float) $item->unit_price * $item->quantity,
        ]);

        $packageItems = $cart->packageItems->map(fn ($item) => [
            'id' => $item->id,
            'item_type' => 'package',
            'product_id' => $item->package_id,
            'product_name' => $item->package?->name,
            'sku' => $item->package?->sku,
            'quantity' => $item->quantity,
            'unit_price' => (float) $item->unit_price,
            'subtotal' => (float) $item->unit_price * $item->quantity,
        ]);

        $items = $productItems->concat($packageItems)->values();

        return [
            'id' => $cart->id,
            'status' => $cart->status,
            'customer' => [
                'id' => $cart->user?->id,
                'name' => $cart->user?->name,
                'email' => $cart->user?->email,
            ],
            'items' => $items,
            'item_count' => $items->sum('quantity'),
            'estimated_total' => $items->sum('subtotal'),
            'updated_at' => $cart->updated_at?->toISOString(),
            'checked_out_at' => $cart->checked_out_at?->toISOString(),
        ];
    }

    private function meta($paginator): array
    {
        return [
            'current_page' => $paginator->currentPage(),
            'last_page' => $paginator->lastPage(),
            'per_page' => $paginator->perPage(),
            'total' => $paginator->total(),
        ];
    }
}
