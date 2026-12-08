<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\Order;
use App\Models\Package;
use App\Models\Product;
use App\Services\ActivityLogger;
use App\Services\NotificationHelper;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OrderMonitoringController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'search' => 'nullable|string|max:100',
            'status' => 'nullable|in:pending,paid,processing,shipped,completed,cancelled',
            'payment_status' => 'nullable|in:pending,awaiting_verification,paid,failed,refunded',
            'needs_approval' => 'nullable|boolean',
            'per_page' => 'nullable|integer|min:1|max:100',
        ]);

        $orders = Order::with(['user:id,name,email', 'items:id,order_id,item_type,product_name,product_sku,quantity,unit_price,subtotal'])
            ->withCount('items')
            ->when($request->search, fn ($q, $search) => $q->where(fn ($inner) => $inner
                ->where('order_number', 'like', "%{$search}%")
                ->orWhere('customer_name', 'like', "%{$search}%")
                ->orWhereHas('user', fn ($u) => $u->where('name', 'like', "%{$search}%")->orWhere('email', 'like', "%{$search}%"))))
            ->when($request->status, fn ($q, $status) => $q->where('status', $status))
            ->when($request->payment_status, fn ($q, $paymentStatus) => $q->where('payment_status', $paymentStatus))
            ->when($request->boolean('needs_approval'), fn ($q) => $q
                ->where('status', '!=', Order::STATUS_CANCELLED)
                ->where(fn ($inner) => $inner
                    ->where('status', Order::STATUS_PENDING)
                    ->orWhereIn('payment_status', ['pending', 'awaiting_verification']))
                ->orderByRaw("CASE WHEN payment_status = 'awaiting_verification' THEN 0 WHEN status = 'pending' THEN 1 ELSE 2 END"))
            ->latest()
            ->paginate($request->integer('per_page', 15));

        return response()->json([
            'success' => true,
            'data' => $orders->through(fn (Order $order) => $this->data($order)),
            'meta' => $this->meta($orders),
        ]);
    }

    public function show(Request $request, Order $order): JsonResponse
    {
        $order->load(['user:id,name,email', 'items.product:id,name,sku']);
        ActivityLogger::log(
            $request->user(),
            'view_order',
            Order::class,
            $order->id,
            "{$request->user()->name} viewed order {$order->order_number}.",
            request: $request,
        );

        return response()->json(['success' => true, 'data' => $this->data($order)]);
    }

    public function updateStatus(Request $request, Order $order): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['required', 'in:pending,paid,processing,shipped,completed,cancelled'],
            'payment_status' => ['nullable', 'in:pending,awaiting_verification,paid,failed,refunded'],
            'tracking_number' => ['nullable', 'string', 'max:120'],
            'shipping_courier' => ['nullable', 'string', 'max:60'],
        ]);

        $oldStatus = $order->status;
        $oldPayment = $order->payment_status;
        $newStatus = $validated['status'];

        DB::transaction(function () use ($order, $validated, $oldStatus, $oldPayment, $newStatus, $request) {
            $order->load('items');

            if ($newStatus === Order::STATUS_CANCELLED && $oldStatus !== Order::STATUS_CANCELLED) {
                foreach ($order->items as $item) {
                    if ($item->product_id) {
                        Product::whereKey($item->product_id)->increment('stock', $item->quantity);
                    }
                    if ($item->package_id) {
                        Package::whereKey($item->package_id)->increment('stock', $item->quantity);
                    }
                }
            }

            $newPaymentStatus = $validated['payment_status']
                ?? ($newStatus === Order::STATUS_PAID
                    ? 'paid'
                    : ($newStatus === Order::STATUS_CANCELLED && $oldPayment !== 'paid' ? 'failed' : $order->payment_status));

            $trackingNumber = $validated['tracking_number'] ?? $order->tracking_number;
            $courier = $validated['shipping_courier'] ?? $order->shipping_courier;

            $order->update([
                'status' => $newStatus,
                'payment_status' => $newPaymentStatus,
                'tracking_number' => $trackingNumber,
                'shipping_courier' => $courier,
                'shipped_at' => ($newStatus === Order::STATUS_SHIPPED && ! $order->shipped_at) ? now() : $order->shipped_at,
            ]);

            $paymentMethodLabel = strtoupper((string) ($order->payment_method ?? 'bank_transfer'));
            if ($newPaymentStatus === 'paid' && $oldPayment !== 'paid') {
                $description = "{$request->user()->name} approved {$paymentMethodLabel} payment & accepted order {$order->order_number} (status: {$newStatus}).";
            } elseif ($newStatus === Order::STATUS_CANCELLED && $oldStatus !== Order::STATUS_CANCELLED) {
                $description = "{$request->user()->name} rejected/cancelled order {$order->order_number} ({$paymentMethodLabel}, payment_status: {$newPaymentStatus}).";
            } else {
                $description = "{$request->user()->name} updated order {$order->order_number} from {$oldStatus} to {$newStatus}.";
            }

            ActivityLogger::log(
                $request->user(),
                'update_order_status',
                Order::class,
                $order->id,
                $description,
                ['status' => $oldStatus, 'payment_status' => $oldPayment],
                ['status' => $order->status, 'payment_status' => $order->payment_status, 'tracking_number' => $order->tracking_number],
                $request,
            );

            if ($order->user_id) {
                if ($newPaymentStatus === 'paid' && $oldPayment !== 'paid') {
                    NotificationHelper::notifyUser(
                        $order->user_id,
                        'order_approved',
                        "Pembayaran Diterima ({$order->order_number})",
                        'Pembayaran Anda telah diverifikasi admin dan pesanan sedang diproses.',
                        'Order',
                        $order->id,
                    );
                } elseif ($newStatus === Order::STATUS_SHIPPED && $oldStatus !== Order::STATUS_SHIPPED) {
                    $resiText = $trackingNumber ? " No. Resi ({$courier}): {$trackingNumber}." : '';
                    NotificationHelper::notifyUser(
                        $order->user_id,
                        'order_shipped',
                        "Pesanan Dikirim ({$order->order_number})",
                        "Pesanan Anda sedang dalam pengiriman.{$resiText}",
                        'Order',
                        $order->id,
                    );
                } elseif ($newStatus === Order::STATUS_CANCELLED && $oldStatus !== Order::STATUS_CANCELLED) {
                    NotificationHelper::notifyUser(
                        $order->user_id,
                        'order_cancelled',
                        "Pesanan Dibatalkan ({$order->order_number})",
                        'Pesanan Anda dibatalkan oleh admin dan stok telah dikembalikan.',
                        'Order',
                        $order->id,
                    );
                }
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Order status updated.',
            'data' => $this->data($order->fresh(['user:id,name,email', 'items'])),
        ]);
    }

    private function data(Order $order): array
    {
        return [
            'id' => $order->id,
            'order_number' => $order->order_number,
            'customer' => [
                'id' => $order->user?->id,
                'name' => $order->customer_name ?? $order->user?->name,
                'email' => $order->customer_email ?? $order->user?->email,
                'phone' => $order->customer_phone,
            ],
            'shipping_address' => $order->shipping_address,
            'shipping_city' => $order->shipping_city,
            'shipping_province' => $order->shipping_province,
            'shipping_postal_code' => $order->shipping_postal_code,
            'shipping_courier' => $order->shipping_courier,
            'shipping_service' => $order->shipping_service,
            'tracking_number' => $order->tracking_number,
            'shipped_at' => $order->shipped_at?->toISOString(),
            'payment_method' => $order->payment_method ?? 'bank_transfer',
            'items' => $order->items->map(fn ($item) => [
                'id' => $item->id,
                'item_type' => $item->item_type ?? 'product',
                'product_name' => $item->product_name,
                'product_sku' => $item->product_sku,
                'quantity' => $item->quantity,
                'unit_price' => (float) $item->unit_price,
                'subtotal' => (float) $item->subtotal,
            ]),
            'item_count' => $order->items->sum('quantity'),
            'subtotal' => (float) ($order->subtotal > 0 ? $order->subtotal : $order->total_amount),
            'coupon_code' => $order->coupon_code,
            'discount_amount' => (float) ($order->discount_amount ?? 0),
            'shipping_cost' => (float) ($order->shipping_cost ?? 0),
            'total_amount' => (float) $order->total_amount,
            'payment_status' => $order->payment_status,
            'payment_reference' => $order->payment_reference,
            'payment_confirmed_at' => $order->payment_confirmed_at?->toISOString(),
            'payment_proof_image' => $order->payment_proof_image,
            'status' => $order->status,
            'notes' => $order->notes,
            'created_at' => $order->created_at?->toISOString(),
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
