<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Models\AdminActivityLog;
use App\Models\Cart;
use App\Models\Category;
use App\Models\Order;
use App\Models\Package;
use App\Models\Product;
use App\Models\RentalBooking;
use App\Models\RentalItem;
use App\Models\Role;
use App\Models\User;
use Illuminate\Http\JsonResponse;

class DashboardController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $totalSales = (float) Order::where('status', '!=', Order::STATUS_CANCELLED)->sum('total_amount');
        $rentalRevenue = (float) RentalBooking::whereIn('status', [
            RentalBooking::STATUS_CONFIRMED,
            RentalBooking::STATUS_ACTIVE,
            RentalBooking::STATUS_RETURNED,
        ])->sum('total_cost');

        $awaitingVerificationOrders = Order::where('status', '!=', Order::STATUS_CANCELLED)
            ->where('payment_status', 'awaiting_verification')
            ->count();

        $needsApprovalOrders = Order::where('status', '!=', Order::STATUS_CANCELLED)
            ->where(fn ($q) => $q
                ->where('status', Order::STATUS_PENDING)
                ->orWhereIn('payment_status', ['pending', 'awaiting_verification']))
            ->count();

        $awaitingVerificationRentals = RentalBooking::where('status', '!=', RentalBooking::STATUS_CANCELLED)
            ->where('payment_status', 'awaiting_verification')
            ->count();

        $needsApprovalRentals = RentalBooking::where('status', '!=', RentalBooking::STATUS_CANCELLED)
            ->where(fn ($q) => $q
                ->where('status', RentalBooking::STATUS_PENDING)
                ->orWhereIn('payment_status', ['pending', 'awaiting_verification']))
            ->count();

        return response()->json(['success' => true, 'data' => [
            'statistics' => [
                'customers' => User::whereHas('role', fn ($q) => $q->where('name', Role::CUSTOMER))->count(),
                'products' => Product::count(),
                'categories' => Category::count(),
                'packages' => Package::count(),
                'rental_items' => RentalItem::count(),
                'orders' => Order::count(),
                'rental_bookings' => RentalBooking::count(),
                'pending_orders' => Order::where('status', Order::STATUS_PENDING)->count(),
                'awaiting_verification_orders' => $awaitingVerificationOrders,
                'needs_approval_orders' => $needsApprovalOrders,
                'pending_rentals' => RentalBooking::where('status', RentalBooking::STATUS_PENDING)->count(),
                'awaiting_verification_rentals' => $awaitingVerificationRentals,
                'needs_approval_rentals' => $needsApprovalRentals,
                'low_stock_products' => Product::whereColumn('stock', '<=', 'low_stock_threshold')->count(),
                'active_carts' => Cart::where('status', 'active')->count(),
                'total_sales' => round($totalSales, 2),
                'rental_revenue' => round($rentalRevenue, 2),
            ],
            'pending_approvals' => Order::with(['user:id,name,email', 'items:id,order_id,product_name,quantity,subtotal'])
                ->withCount('items')
                ->where('status', '!=', Order::STATUS_CANCELLED)
                ->where(fn ($q) => $q
                    ->where('status', Order::STATUS_PENDING)
                    ->orWhereIn('payment_status', ['pending', 'awaiting_verification']))
                ->orderByRaw("CASE WHEN payment_status = 'awaiting_verification' THEN 0 ELSE 1 END")
                ->latest()
                ->limit(15)
                ->get()
                ->map(fn (Order $o) => [
                    'id' => $o->id,
                    'order_number' => $o->order_number,
                    'customer_name' => $o->customer_name ?? $o->user?->name,
                    'customer_email' => $o->customer_email ?? $o->user?->email,
                    'customer_phone' => $o->customer_phone,
                    'total_amount' => (float) $o->total_amount,
                    'payment_method' => $o->payment_method ?? 'bank_transfer',
                    'payment_status' => $o->payment_status,
                    'payment_reference' => $o->payment_reference,
                    'payment_confirmed_at' => $o->payment_confirmed_at?->toISOString(),
                    'payment_proof_image' => $o->payment_proof_image,
                    'status' => $o->status,
                    'items_count' => $o->items_count,
                    'items' => $o->items->map(fn ($item) => [
                        'product_name' => $item->product_name,
                        'quantity' => $item->quantity,
                        'subtotal' => (float) $item->subtotal,
                    ]),
                    'created_at' => $o->created_at?->toISOString(),
                ]),
            'pending_rental_approvals' => RentalBooking::with(['user:id,name,email', 'rentalItem:id,name'])
                ->where('status', '!=', RentalBooking::STATUS_CANCELLED)
                ->where(fn ($q) => $q
                    ->where('status', RentalBooking::STATUS_PENDING)
                    ->orWhereIn('payment_status', ['pending', 'awaiting_verification']))
                ->orderByRaw("CASE WHEN payment_status = 'awaiting_verification' THEN 0 ELSE 1 END")
                ->latest()
                ->limit(10)
                ->get()
                ->map(fn (RentalBooking $b) => [
                    'id' => $b->id,
                    'booking_number' => $b->booking_number,
                    'rental_item_name' => $b->rentalItem?->name,
                    'customer_name' => $b->customer_name ?? $b->user?->name,
                    'customer_phone' => $b->customer_phone,
                    'start_date' => $b->start_date?->toDateString(),
                    'end_date' => $b->end_date?->toDateString(),
                    'duration_days' => $b->duration_days,
                    'quantity' => $b->quantity,
                    'total_cost' => (float) $b->total_cost,
                    'payment_status' => $b->payment_status,
                    'payment_reference' => $b->payment_reference,
                    'payment_confirmed_at' => $b->payment_confirmed_at?->toISOString(),
                    'payment_proof_image' => $b->payment_proof_image,
                    'status' => $b->status,
                    'created_at' => $b->created_at?->toISOString(),
                ]),
            'recent_orders' => Order::with('user:id,name,email')->latest()->limit(5)->get()->map(fn (Order $o) => [
                'id' => $o->id,
                'order_number' => $o->order_number,
                'customer_name' => $o->customer_name ?? $o->user?->name,
                'total_amount' => (float) $o->total_amount,
                'payment_method' => $o->payment_method ?? 'bank_transfer',
                'payment_reference' => $o->payment_reference,
                'status' => $o->status,
                'payment_status' => $o->payment_status,
                'created_at' => $o->created_at?->toISOString(),
            ]),
            'low_stock_items' => Product::whereColumn('stock', '<=', 'low_stock_threshold')
                ->orderBy('stock')
                ->limit(6)
                ->get(['id', 'name', 'sku', 'stock', 'low_stock_threshold']),
            'recent_activity' => AdminActivityLog::with('admin:id,name')->latest()->limit(8)->get()->map(fn ($log) => [
                'id' => $log->id,
                'admin_name' => $log->admin?->name,
                'action' => $log->action,
                'description' => $log->description,
                'created_at' => $log->created_at?->toISOString(),
            ]),
        ]]);
    }
}
