<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\Customer\CheckoutRequest;
use App\Http\Resources\OrderResource;
use App\Models\Cart;
use App\Models\Coupon;
use App\Models\Order;
use App\Models\OrderItem;
use App\Models\Package;
use App\Models\Product;
use App\Services\NotificationHelper;
use App\Services\RecommendationService;
use App\Services\ShippingCalculator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class OrderController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $orders = Order::with(['items'])
            ->where('user_id', $request->user()->id)
            ->latest()
            ->paginate(max(1, min(50, (int) $request->input('per_page', 15))));

        return response()->json([
            'success' => true,
            'data' => OrderResource::collection($orders->items()),
            'meta' => [
                'current_page' => $orders->currentPage(),
                'last_page' => $orders->lastPage(),
                'per_page' => $orders->perPage(),
                'total' => $orders->total(),
            ],
        ]);
    }

    public function show(Request $request, Order $order): JsonResponse
    {
        if ($order->user_id !== $request->user()->id) {
            abort(403, 'You are not authorized to view this order.');
        }

        $order->load(['items', 'user']);

        return response()->json([
            'success' => true,
            'data' => new OrderResource($order),
        ]);
    }

    public function checkout(CheckoutRequest $request): JsonResponse
    {
        $user = $request->user();
        $validated = $request->validated();

        $order = DB::transaction(function () use ($user, $validated) {
            $cart = Cart::with(['items', 'packageItems'])
                ->where('user_id', $user->id)
                ->where('status', 'active')
                ->lockForUpdate()
                ->first();

            if (! $cart || ($cart->items->isEmpty() && $cart->packageItems->isEmpty())) {
                throw ValidationException::withMessages([
                    'cart' => ['Your shopping cart is empty.'],
                ]);
            }

            $subtotal = 0.0;
            $pendingItems = [];

            foreach ($cart->items as $cartItem) {
                $product = Product::lockForUpdate()->find($cartItem->product_id);
                if (! $product || ! $product->is_active) {
                    throw ValidationException::withMessages([
                        'cart' => ['One of the products in your cart is no longer available.'],
                    ]);
                }
                if ($product->stock < $cartItem->quantity) {
                    throw ValidationException::withMessages([
                        'stock' => ["Insufficient stock for {$product->name} ({$product->stock} remaining)."],
                    ]);
                }

                $unitPrice = (float) $product->price;
                $lineSubtotal = round($unitPrice * $cartItem->quantity, 2);
                $subtotal += $lineSubtotal;

                $product->decrement('stock', $cartItem->quantity);
                $product->increment('sales_count', $cartItem->quantity);

                $pendingItems[] = [
                    'item_type' => 'product',
                    'product_id' => $product->id,
                    'package_id' => null,
                    'product_name' => $product->name,
                    'product_sku' => $product->sku,
                    'quantity' => $cartItem->quantity,
                    'unit_price' => $unitPrice,
                    'subtotal' => $lineSubtotal,
                ];
            }

            foreach ($cart->packageItems as $cartPkg) {
                $package = Package::lockForUpdate()->find($cartPkg->package_id);
                if (! $package || ! $package->is_active) {
                    throw ValidationException::withMessages([
                        'cart' => ['One of the packages in your cart is no longer available.'],
                    ]);
                }
                if ($package->stock < $cartPkg->quantity) {
                    throw ValidationException::withMessages([
                        'stock' => ["Insufficient stock for package {$package->name} ({$package->stock} remaining)."],
                    ]);
                }

                $unitPrice = (float) $package->price;
                $lineSubtotal = round($unitPrice * $cartPkg->quantity, 2);
                $subtotal += $lineSubtotal;

                $package->decrement('stock', $cartPkg->quantity);

                $pendingItems[] = [
                    'item_type' => 'package',
                    'product_id' => null,
                    'package_id' => $package->id,
                    'product_name' => $package->name,
                    'product_sku' => $package->sku,
                    'quantity' => $cartPkg->quantity,
                    'unit_price' => $unitPrice,
                    'subtotal' => $lineSubtotal,
                ];
            }

            $shippingRate = ShippingCalculator::resolveCost(
                $validated['shipping_province'] ?? null,
                $validated['shipping_courier'] ?? null,
                $validated['shipping_service'] ?? null,
            );
            $shippingCost = $shippingRate ? (float) $shippingRate['cost'] : 0.0;

            $couponCode = null;
            $discountAmount = 0.0;
            if (! empty($validated['coupon_code'])) {
                $code = strtoupper(trim((string) $validated['coupon_code']));
                $coupon = Coupon::where('code', $code)->where('is_active', true)->lockForUpdate()->first();
                if (! $coupon) {
                    throw ValidationException::withMessages([
                        'coupon_code' => ['Kode voucher tidak valid atau tidak aktif.'],
                    ]);
                }
                if ($coupon->expires_at && $coupon->expires_at->isPast()) {
                    throw ValidationException::withMessages([
                        'coupon_code' => ['Kode voucher sudah kedaluwarsa.'],
                    ]);
                }
                if ($coupon->usage_limit !== null && $coupon->used_count >= $coupon->usage_limit) {
                    throw ValidationException::withMessages([
                        'coupon_code' => ['Kuota voucher sudah habis.'],
                    ]);
                }
                if ($subtotal < (float) $coupon->min_order_amount) {
                    throw ValidationException::withMessages([
                        'coupon_code' => ['Total belanja belum memenuhi minimum voucher.'],
                    ]);
                }
                $discountAmount = $coupon->computeDiscount($subtotal);
                $couponCode = $coupon->code;
                $coupon->increment('used_count');
            }

            $totalAmount = round(max(0.0, $subtotal - $discountAmount) + $shippingCost, 2);

            $order = Order::create([
                'order_number' => 'SVS-'.now()->format('Ymd').'-'.strtoupper(Str::random(6)),
                'user_id' => $user->id,
                'customer_name' => $validated['customer_name'],
                'customer_email' => $validated['customer_email'],
                'customer_phone' => $validated['customer_phone'],
                'shipping_address' => $validated['shipping_address'],
                'shipping_city' => $validated['shipping_city'],
                'shipping_province' => $validated['shipping_province'],
                'shipping_postal_code' => $validated['shipping_postal_code'],
                'shipping_courier' => $shippingRate['courier'] ?? ($validated['shipping_courier'] ?? null),
                'shipping_service' => $shippingRate['service'] ?? ($validated['shipping_service'] ?? null),
                'payment_method' => $validated['payment_method'],
                'subtotal' => round($subtotal, 2),
                'coupon_code' => $couponCode,
                'discount_amount' => round($discountAmount, 2),
                'shipping_cost' => round($shippingCost, 2),
                'total_amount' => $totalAmount,
                'payment_status' => 'pending',
                'status' => Order::STATUS_PENDING,
                'notes' => $validated['notes'] ?? null,
            ]);

            foreach ($pendingItems as $line) {
                OrderItem::create($line + ['order_id' => $order->id]);
                if (($line['item_type'] ?? null) === 'product' && ! empty($line['product_id'])) {
                    app(RecommendationService::class)->track([
                        'event_type' => 'purchase',
                        'product_id' => $line['product_id'],
                    ], $user);
                }
            }

            $cart->update([
                'status' => 'checked_out',
                'checked_out_at' => now(),
            ]);

            NotificationHelper::notifyAdmins(
                'new_order',
                "Order Baru {$order->order_number}",
                "{$order->customer_name} membuat pesanan senilai Rp ".number_format((float) $order->total_amount, 0, ',', '.').'.',
                'Order',
                $order->id,
            );

            return $order->load(['items', 'user']);
        });

        return response()->json([
            'success' => true,
            'message' => 'Order placed successfully.',
            'data' => new OrderResource($order),
        ], 201);
    }
}
