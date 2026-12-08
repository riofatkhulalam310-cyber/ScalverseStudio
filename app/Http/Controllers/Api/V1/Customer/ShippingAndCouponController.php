<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Models\Coupon;
use App\Services\ShippingCalculator;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class ShippingAndCouponController extends Controller
{
    public function shippingRates(Request $request): JsonResponse
    {
        $province = $request->query('province');

        return response()->json([
            'success' => true,
            'data' => ShippingCalculator::ratesForProvince($province),
        ]);
    }

    public function coupons(): JsonResponse
    {
        $coupons = Coupon::where('is_active', true)
            ->where(fn ($q) => $q->whereNull('expires_at')->orWhere('expires_at', '>', now()))
            ->orderBy('min_order_amount')
            ->get()
            ->map(fn (Coupon $c) => [
                'code' => $c->code,
                'title' => $c->title,
                'discount_type' => $c->discount_type,
                'discount_value' => (float) $c->discount_value,
                'min_order_amount' => (float) $c->min_order_amount,
                'max_discount_amount' => $c->max_discount_amount !== null ? (float) $c->max_discount_amount : null,
            ]);

        return response()->json([
            'success' => true,
            'data' => $coupons,
        ]);
    }

    public function validateCoupon(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'code' => ['required', 'string', 'max:50'],
            'subtotal' => ['required', 'numeric', 'min:0'],
        ]);

        $code = strtoupper(trim($validated['code']));
        $subtotal = (float) $validated['subtotal'];

        $coupon = Coupon::where('code', $code)->where('is_active', true)->first();
        if (! $coupon) {
            throw ValidationException::withMessages([
                'code' => ['Kode voucher tidak ditemukan atau sudah tidak aktif.'],
            ]);
        }

        if ($coupon->expires_at && $coupon->expires_at->isPast()) {
            throw ValidationException::withMessages([
                'code' => ['Kode voucher ini sudah kedaluwarsa.'],
            ]);
        }

        if ($coupon->usage_limit !== null && $coupon->used_count >= $coupon->usage_limit) {
            throw ValidationException::withMessages([
                'code' => ['Kuota penggunaan voucher sudah habis.'],
            ]);
        }

        if ($subtotal < (float) $coupon->min_order_amount) {
            $minFmt = number_format((float) $coupon->min_order_amount, 0, ',', '.');
            throw ValidationException::withMessages([
                'code' => ["Minimum belanja untuk voucher ini adalah Rp {$minFmt}."],
            ]);
        }

        $discount = $coupon->computeDiscount($subtotal);

        return response()->json([
            'success' => true,
            'message' => 'Voucher berhasil diterapkan!',
            'data' => [
                'code' => $coupon->code,
                'title' => $coupon->title,
                'discount_type' => $coupon->discount_type,
                'discount_value' => (float) $coupon->discount_value,
                'discount_amount' => $discount,
            ],
        ]);
    }
}
