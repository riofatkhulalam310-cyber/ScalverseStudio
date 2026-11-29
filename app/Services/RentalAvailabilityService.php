<?php

namespace App\Services;

use App\Models\RentalBooking;
use App\Models\RentalItem;
use Carbon\CarbonImmutable;

class RentalAvailabilityService
{
    public function availableUnits(
        RentalItem $item,
        string $startDate,
        string $endDate,
        ?int $ignoreBookingId = null,
    ): int {
        $booked = (int) RentalBooking::query()
            ->where('rental_item_id', $item->id)
            ->whereIn('status', RentalBooking::ACTIVE_STATUSES)
            ->when($ignoreBookingId, fn ($q) => $q->whereKeyNot($ignoreBookingId))
            ->whereDate('start_date', '<=', $endDate)
            ->whereDate('end_date', '>=', $startDate)
            ->sum('quantity');

        return max(0, $item->total_units - $booked);
    }

    public function calculateCost(
        RentalItem $item,
        string $startDate,
        string $endDate,
        int $quantity,
    ): array {
        $start = CarbonImmutable::parse($startDate)->startOfDay();
        $end = CarbonImmutable::parse($endDate)->startOfDay();
        $durationDays = max(1, (int) $start->diffInDays($end) + 1);

        $dailyRate = (float) $item->daily_rate;
        $depositPerUnit = (float) $item->deposit_amount;
        $rentalSubtotal = round($dailyRate * $durationDays * $quantity, 2);
        $depositTotal = round($depositPerUnit * $quantity, 2);

        return [
            'duration_days' => $durationDays,
            'daily_rate' => $dailyRate,
            'rental_subtotal' => $rentalSubtotal,
            'deposit_total' => $depositTotal,
            'total_cost' => round($rentalSubtotal + $depositTotal, 2),
        ];
    }
}
