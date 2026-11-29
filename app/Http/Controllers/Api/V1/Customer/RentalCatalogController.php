<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\RentalItemResource;
use App\Models\RentalItem;
use App\Services\RentalAvailabilityService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RentalCatalogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = RentalItem::with('category')->where('is_active', true);

        if ($request->filled('search')) {
            $term = '%'.$request->string('search')->trim()->toString().'%';
            $query->where(function ($q) use ($term) {
                $q->where('name', 'like', $term)
                    ->orWhere('series', 'like', $term)
                    ->orWhere('sku', 'like', $term);
            });
        }

        if ($request->filled('category')) {
            $query->whereHas('category', fn ($q) => $q->where('slug', $request->input('category')));
        }

        if ($request->boolean('in_stock')) {
            $query->where('total_units', '>', 0);
        }

        match ($request->input('sort', 'newest')) {
            'price_asc' => $query->orderBy('daily_rate', 'asc'),
            'price_desc' => $query->orderBy('daily_rate', 'desc'),
            'name' => $query->orderBy('name', 'asc'),
            default => $query->orderByDesc('is_featured')->latest(),
        };

        $items = $query->paginate(max(1, min(50, (int) $request->input('per_page', 12))));

        return response()->json([
            'success' => true,
            'data' => RentalItemResource::collection($items->items()),
            'meta' => [
                'current_page' => $items->currentPage(),
                'last_page' => $items->lastPage(),
                'per_page' => $items->perPage(),
                'total' => $items->total(),
            ],
        ]);
    }

    public function show(string $slug): JsonResponse
    {
        $item = RentalItem::with('category')
            ->where('is_active', true)
            ->where('slug', $slug)
            ->firstOrFail();

        return response()->json([
            'success' => true,
            'data' => new RentalItemResource($item),
        ]);
    }

    public function availability(Request $request, string $slug, RentalAvailabilityService $service): JsonResponse
    {
        $validated = $request->validate([
            'start_date' => ['required', 'date', 'after_or_equal:today'],
            'end_date' => ['required', 'date', 'after_or_equal:start_date'],
            'quantity' => ['nullable', 'integer', 'min:1', 'max:20'],
        ]);

        $item = RentalItem::where('is_active', true)->where('slug', $slug)->firstOrFail();
        $quantity = (int) ($validated['quantity'] ?? 1);
        $available = $service->availableUnits($item, $validated['start_date'], $validated['end_date']);
        $cost = $service->calculateCost($item, $validated['start_date'], $validated['end_date'], $quantity);

        return response()->json([
            'success' => true,
            'data' => [
                'available_units' => $available,
                'requested_quantity' => $quantity,
                'is_available' => $available >= $quantity,
                'pricing' => $cost,
            ],
        ]);
    }
}
