<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\OrderResource;
use App\Http\Resources\RentalBookingResource;
use App\Models\Order;
use App\Models\RentalBooking;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class PaymentController extends Controller
{
    public function qrisConfig(): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => [
                'merchant_name' => config('payment.qris_merchant_name'),
                'nmid' => config('payment.qris_nmid'),
                'image_url' => config('payment.qris_image_url'),
                'supported_apps' => config('payment.supported_apps'),
            ],
        ]);
    }

    public function confirmOrderPayment(Request $request, Order $order): JsonResponse
    {
        if ($order->user_id !== $request->user()->id) {
            abort(403, 'You are not authorized to confirm payment for this order.');
        }

        if ($order->status === Order::STATUS_CANCELLED) {
            throw ValidationException::withMessages([
                'order' => ['Cancelled orders cannot be confirmed for payment.'],
            ]);
        }

        if ($order->payment_status === 'paid') {
            throw ValidationException::withMessages([
                'order' => ['This order has already been verified as paid.'],
            ]);
        }

        $validated = $request->validate([
            'payment_reference' => ['nullable', 'string', 'max:120'],
        ]);

        $order->update([
            'payment_status' => 'awaiting_verification',
            'payment_reference' => $validated['payment_reference'] ?? $order->payment_reference,
            'payment_confirmed_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Payment confirmation submitted. Admin will verify shortly.',
            'data' => new OrderResource($order->fresh(['items', 'user'])),
        ]);
    }

    public function confirmRentalPayment(Request $request, RentalBooking $rentalBooking): JsonResponse
    {
        if ($rentalBooking->user_id !== $request->user()->id) {
            abort(403, 'You are not authorized to confirm payment for this rental booking.');
        }

        if ($rentalBooking->status === RentalBooking::STATUS_CANCELLED) {
            throw ValidationException::withMessages([
                'rental' => ['Cancelled rental bookings cannot be confirmed for payment.'],
            ]);
        }

        if ($rentalBooking->payment_status === 'paid') {
            throw ValidationException::withMessages([
                'rental' => ['This rental booking has already been verified as paid.'],
            ]);
        }

        $validated = $request->validate([
            'payment_reference' => ['nullable', 'string', 'max:120'],
        ]);

        $rentalBooking->update([
            'payment_status' => 'awaiting_verification',
            'payment_reference' => $validated['payment_reference'] ?? $rentalBooking->payment_reference,
            'payment_confirmed_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Rental payment confirmation submitted.',
            'data' => new RentalBookingResource($rentalBooking->fresh(['rentalItem', 'user'])),
        ]);
    }
}
