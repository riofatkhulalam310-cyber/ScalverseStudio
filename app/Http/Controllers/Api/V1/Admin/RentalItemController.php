<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\Admin\SaveRentalItemRequest;
use App\Http\Resources\RentalItemResource;
use App\Models\RentalBooking;
use App\Models\RentalItem;
use App\Services\ActivityLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class RentalItemController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = RentalItem::with('category');
        if ($request->filled('search')) {
            $term = '%'.$request->string('search')->trim()->toString().'%';
            $query->where(fn ($q) => $q->where('name', 'like', $term)->orWhere('sku', 'like', $term));
        }

        $items = $query->latest()->paginate(max(1, min(100, $request->integer('per_page', 20))));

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

    public function store(SaveRentalItemRequest $request): JsonResponse
    {
        $data = $request->validated();
        $item = RentalItem::create($data + ['slug' => $this->uniqueSlug($data['name'])]);

        ActivityLogger::log(
            $request->user(),
            'create_rental_item',
            RentalItem::class,
            $item->id,
            "{$request->user()->name} created rental item {$item->name}.",
            request: $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Rental item created.',
            'data' => new RentalItemResource($item->load('category')),
        ], 201);
    }

    public function show(RentalItem $rental): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => new RentalItemResource($rental->load('category')),
        ]);
    }

    public function update(SaveRentalItemRequest $request, RentalItem $rental): JsonResponse
    {
        $data = $request->validated();
        if ($data['name'] !== $rental->name) {
            $data['slug'] = $this->uniqueSlug($data['name'], $rental->id);
        }
        $rental->update($data);

        ActivityLogger::log(
            $request->user(),
            'update_rental_item',
            RentalItem::class,
            $rental->id,
            "{$request->user()->name} updated rental item {$rental->name}.",
            request: $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Rental item updated.',
            'data' => new RentalItemResource($rental->fresh('category')),
        ]);
    }

    public function destroy(Request $request, RentalItem $rental): JsonResponse
    {
        $hasBookings = RentalBooking::where('rental_item_id', $rental->id)->exists();
        if ($hasBookings) {
            throw ValidationException::withMessages([
                'rental' => ['Rental item has booking records and cannot be deleted. Deactivate it instead.'],
            ]);
        }

        $name = $rental->name;
        $id = $rental->id;
        $rental->delete();

        ActivityLogger::log(
            $request->user(),
            'delete_rental_item',
            RentalItem::class,
            $id,
            "{$request->user()->name} deleted rental item {$name}.",
            request: $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Rental item deleted.',
        ]);
    }

    private function uniqueSlug(string $name, ?int $ignoreId = null): string
    {
        $base = Str::slug($name) ?: 'rental';
        $slug = $base;
        $suffix = 2;
        while (RentalItem::where('slug', $slug)->when($ignoreId, fn ($q) => $q->whereKeyNot($ignoreId))->exists()) {
            $slug = $base.'-'.$suffix++;
        }

        return $slug;
    }
}
