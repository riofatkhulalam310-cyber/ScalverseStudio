<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Resources\RentalBookingResource;
use App\Models\RentalBooking;
use App\Models\RentalItem;
use App\Services\ActivityLogger;
use App\Services\NotificationHelper;
use App\Services\RentalAvailabilityService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class RentalBookingController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', 'in:pending,confirmed,active,returned,cancelled'],
            'payment_status' => ['nullable', 'in:pending,awaiting_verification,paid,failed,refunded'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);

        $bookings = RentalBooking::with(['user:id,name,email', 'rentalItem'])
            ->when($request->search, function ($q, $search) {
                $q->where(fn ($inner) => $inner->where('booking_number', 'like', "%{$search}%")
                    ->orWhere('customer_name', 'like', "%{$search}%")
                    ->orWhereHas('rentalItem', fn ($r) => $r->where('name', 'like', "%{$search}%")));
            })
            ->when($request->status, fn ($q, $status) => $q->where('status', $status))
            ->when($request->payment_status, fn ($q, $paymentStatus) => $q->where('payment_status', $paymentStatus))
            ->latest()
            ->paginate($request->integer('per_page', 20));

        return response()->json([
            'success' => true,
            'data' => RentalBookingResource::collection($bookings->items()),
            'meta' => [
                'current_page' => $bookings->currentPage(),
                'last_page' => $bookings->lastPage(),
                'per_page' => $bookings->perPage(),
                'total' => $bookings->total(),
            ],
        ]);
    }

    public function show(RentalBooking $rentalBooking): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => new RentalBookingResource($rentalBooking->load(['user', 'rentalItem'])),
        ]);
    }

    public function updateStatus(
        Request $request,
        RentalBooking $rentalBooking,
        RentalAvailabilityService $service,
    ): JsonResponse {
        $validated = $request->validate([
            'status' => ['required', 'in:pending,confirmed,active,returned,cancelled'],
            'payment_status' => ['nullable', 'in:pending,awaiting_verification,paid,failed,refunded'],
            'admin_notes' => ['nullable', 'string', 'max:1000'],
        ]);

        $newStatus = $validated['status'];
        $oldStatus = $rentalBooking->status;
        $oldPayment = $rentalBooking->payment_status;

        DB::transaction(function () use ($rentalBooking, $newStatus, $oldStatus, $oldPayment, $validated, $service, $request) {
            if (in_array($newStatus, RentalBooking::ACTIVE_STATUSES, true)
                && ! in_array($oldStatus, RentalBooking::ACTIVE_STATUSES, true)) {
                $item = RentalItem::lockForUpdate()->findOrFail($rentalBooking->rental_item_id);
                $avail = $service->availableUnits(
                    $item,
                    $rentalBooking->start_date->toDateString(),
                    $rentalBooking->end_date->toDateString(),
                    $rentalBooking->id,
                );
                if ($avail < $rentalBooking->quantity) {
                    throw ValidationException::withMessages([
                        'status' => ["Cannot restore booking: only {$avail} unit(s) available for those dates."],
                    ]);
                }
            }

            $newPaymentStatus = $validated['payment_status']
                ?? ($newStatus === RentalBooking::STATUS_CANCELLED && $oldPayment !== 'paid'
                    ? 'failed'
                    : $rentalBooking->payment_status);

            $updates = [
                'status' => $newStatus,
                'payment_status' => $newPaymentStatus,
                'admin_notes' => $validated['admin_notes'] ?? $rentalBooking->admin_notes,
            ];

            if ($newStatus === RentalBooking::STATUS_CONFIRMED && ! $rentalBooking->confirmed_at) {
                $updates['confirmed_at'] = now();
            }
            if ($newStatus === RentalBooking::STATUS_RETURNED && ! $rentalBooking->returned_at) {
                $updates['returned_at'] = now();
            }

            $rentalBooking->update($updates);

            $description = ($newPaymentStatus === 'paid' && $oldPayment !== 'paid')
                ? "{$request->user()->name} approved payment & updated rental {$rentalBooking->booking_number} to {$newStatus}."
                : "{$request->user()->name} updated rental {$rentalBooking->booking_number} from {$oldStatus} to {$newStatus} (payment: {$newPaymentStatus}).";

            ActivityLogger::log(
                $request->user(),
                'update_rental_status',
                RentalBooking::class,
                $rentalBooking->id,
                $description,
                ['status' => $oldStatus, 'payment_status' => $oldPayment],
                ['status' => $newStatus, 'payment_status' => $newPaymentStatus],
                $request,
            );

            if ($rentalBooking->user_id) {
                if ($newPaymentStatus === 'paid' && $oldPayment !== 'paid') {
                    NotificationHelper::notifyUser(
                        $rentalBooking->user_id,
                        'rental_approved',
                        "Pembayaran Rental Diterima ({$rentalBooking->booking_number})",
                        "Booking rental Anda telah dikonfirmasi admin ({$newStatus}).",
                        'RentalBooking',
                        $rentalBooking->id,
                    );
                } elseif ($newStatus === RentalBooking::STATUS_CANCELLED && $oldStatus !== RentalBooking::STATUS_CANCELLED) {
                    NotificationHelper::notifyUser(
                        $rentalBooking->user_id,
                        'rental_cancelled',
                        "Booking Rental Dibatalkan ({$rentalBooking->booking_number})",
                        'Booking rental Anda dibatalkan oleh admin.',
                        'RentalBooking',
                        $rentalBooking->id,
                    );
                }
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Rental booking status updated.',
            'data' => new RentalBookingResource($rentalBooking->fresh(['user', 'rentalItem'])),
        ]);
    }
}
