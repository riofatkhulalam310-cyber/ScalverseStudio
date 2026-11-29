<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\Customer\StoreRentalBookingRequest;
use App\Http\Resources\RentalBookingResource;
use App\Models\RentalBooking;
use App\Models\RentalItem;
use App\Services\RentalAvailabilityService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class RentalBookingController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $bookings = RentalBooking::with(['rentalItem'])
            ->where('user_id', $request->user()->id)
            ->latest()
            ->paginate(max(1, min(50, (int) $request->input('per_page', 15))));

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

    public function store(StoreRentalBookingRequest $request, RentalAvailabilityService $service): JsonResponse
    {
        $validated = $request->validated();
        $user = $request->user();

        $booking = DB::transaction(function () use ($validated, $user, $service) {
            $item = RentalItem::where('is_active', true)
                ->lockForUpdate()
                ->findOrFail($validated['rental_item_id']);

            $available = $service->availableUnits($item, $validated['start_date'], $validated['end_date']);
            if ($available < $validated['quantity']) {
                throw ValidationException::withMessages([
                    'start_date' => ["Selected dates only have {$available} unit(s) available."],
                ]);
            }

            $pricing = $service->calculateCost(
                $item,
                $validated['start_date'],
                $validated['end_date'],
                $validated['quantity'],
            );

            return RentalBooking::create([
                'booking_number' => 'RNT-'.now()->format('Ymd').'-'.strtoupper(Str::random(6)),
                'user_id' => $user->id,
                'rental_item_id' => $item->id,
                'quantity' => $validated['quantity'],
                'start_date' => $validated['start_date'],
                'end_date' => $validated['end_date'],
                'duration_days' => $pricing['duration_days'],
                'daily_rate' => $pricing['daily_rate'],
                'deposit_amount' => $pricing['deposit_total'],
                'total_cost' => $pricing['total_cost'],
                'status' => RentalBooking::STATUS_PENDING,
                'customer_name' => $validated['customer_name'],
                'customer_phone' => $validated['customer_phone'],
                'shipping_address' => $validated['shipping_address'],
                'notes' => $validated['notes'] ?? null,
            ])->load(['rentalItem', 'user']);
        });

        return response()->json([
            'success' => true,
            'message' => 'Rental booking submitted.',
            'data' => new RentalBookingResource($booking),
        ], 201);
    }

    public function cancel(Request $request, RentalBooking $rentalBooking): JsonResponse
    {
        if ($rentalBooking->user_id !== $request->user()->id) {
            abort(403, 'Unauthorized rental booking access.');
        }

        if ($rentalBooking->status !== RentalBooking::STATUS_PENDING) {
            throw ValidationException::withMessages([
                'status' => ['Only pending rental bookings can be cancelled by customer.'],
            ]);
        }

        $rentalBooking->update(['status' => RentalBooking::STATUS_CANCELLED]);

        return response()->json([
            'success' => true,
            'message' => 'Rental booking cancelled.',
            'data' => new RentalBookingResource($rentalBooking->load(['rentalItem', 'user'])),
        ]);
    }
}
