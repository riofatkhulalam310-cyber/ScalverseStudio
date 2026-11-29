<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Http\Resources\PackageResource;
use App\Models\Package;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PackageCatalogController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Package::with(['category', 'components'])
            ->where('is_active', true);

        if ($request->filled('search')) {
            $term = '%'.$request->string('search')->trim()->toString().'%';
            $query->where(function ($q) use ($term) {
                $q->where('name', 'like', $term)
                    ->orWhere('description', 'like', $term)
                    ->orWhere('sku', 'like', $term);
            });
        }

        if ($request->filled('package_type')) {
            $query->where('package_type', $request->input('package_type'));
        }

        if ($request->filled('availability_status')) {
            $query->where('availability_status', $request->input('availability_status'));
        }

        if ($request->boolean('in_stock')) {
            $query->where('stock', '>', 0);
        }

        match ($request->input('sort', 'newest')) {
            'price_asc' => $query->orderBy('price', 'asc'),
            'price_desc' => $query->orderBy('price', 'desc'),
            'name' => $query->orderBy('name', 'asc'),
            default => $query->orderByDesc('is_featured')->latest(),
        };

        $packages = $query->paginate(max(1, min(50, (int) $request->input('per_page', 12))));

        return response()->json([
            'success' => true,
            'data' => PackageResource::collection($packages->items()),
            'meta' => [
                'current_page' => $packages->currentPage(),
                'last_page' => $packages->lastPage(),
                'per_page' => $packages->perPage(),
                'total' => $packages->total(),
            ],
        ]);
    }

    public function show(string $slug): JsonResponse
    {
        $package = Package::with(['category', 'components.product'])
            ->where('is_active', true)
            ->where('slug', $slug)
            ->firstOrFail();

        return response()->json([
            'success' => true,
            'data' => new PackageResource($package),
        ]);
    }
}
