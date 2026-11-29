<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\Admin\SavePackageRequest;
use App\Http\Resources\PackageResource;
use App\Models\CartPackageItem;
use App\Models\Package;
use App\Services\ActivityLogger;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class PackageController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Package::with(['category', 'components']);

        if ($request->filled('search')) {
            $term = '%'.$request->string('search')->trim()->toString().'%';
            $query->where(fn ($q) => $q->where('name', 'like', $term)->orWhere('sku', 'like', $term));
        }

        $packages = $query->latest()->paginate(max(1, min(100, $request->integer('per_page', 20))));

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

    public function store(SavePackageRequest $request): JsonResponse
    {
        $data = $request->validated();
        $components = $data['components'];
        unset($data['components']);

        $package = DB::transaction(function () use ($data, $components, $request) {
            $package = Package::create($data + ['slug' => $this->uniqueSlug($data['name'])]);
            foreach ($components as $component) {
                $package->components()->create($component);
            }

            ActivityLogger::log(
                $request->user(),
                'create_package',
                Package::class,
                $package->id,
                "{$request->user()->name} created package {$package->name}.",
                request: $request,
            );

            return $package->load(['category', 'components']);
        });

        return response()->json([
            'success' => true,
            'message' => 'Package created.',
            'data' => new PackageResource($package),
        ], 201);
    }

    public function show(Package $package): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => new PackageResource($package->load(['category', 'components'])),
        ]);
    }

    public function update(SavePackageRequest $request, Package $package): JsonResponse
    {
        $data = $request->validated();
        $components = $data['components'];
        unset($data['components']);

        DB::transaction(function () use ($package, $data, $components, $request) {
            if ($data['name'] !== $package->name) {
                $data['slug'] = $this->uniqueSlug($data['name'], $package->id);
            }
            $package->update($data);
            $package->components()->delete();
            foreach ($components as $component) {
                $package->components()->create($component);
            }

            ActivityLogger::log(
                $request->user(),
                'update_package',
                Package::class,
                $package->id,
                "{$request->user()->name} updated package {$package->name}.",
                request: $request,
            );
        });

        return response()->json([
            'success' => true,
            'message' => 'Package updated.',
            'data' => new PackageResource($package->fresh(['category', 'components'])),
        ]);
    }

    public function destroy(Request $request, Package $package): JsonResponse
    {
        if (CartPackageItem::where('package_id', $package->id)->exists()) {
            throw ValidationException::withMessages([
                'package' => ['Package is currently in customer carts. Deactivate it instead of deleting.'],
            ]);
        }

        $name = $package->name;
        $id = $package->id;
        $package->delete();

        ActivityLogger::log(
            $request->user(),
            'delete_package',
            Package::class,
            $id,
            "{$request->user()->name} deleted package {$name}.",
            request: $request,
        );

        return response()->json([
            'success' => true,
            'message' => 'Package deleted.',
        ]);
    }

    private function uniqueSlug(string $name, ?int $ignoreId = null): string
    {
        $base = Str::slug($name) ?: 'package';
        $slug = $base;
        $suffix = 2;
        while (Package::where('slug', $slug)->when($ignoreId, fn ($q) => $q->whereKeyNot($ignoreId))->exists()) {
            $slug = $base.'-'.$suffix++;
        }

        return $slug;
    }
}
