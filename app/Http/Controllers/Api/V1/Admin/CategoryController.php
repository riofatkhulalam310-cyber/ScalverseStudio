<?php

namespace App\Http\Controllers\Api\V1\Admin;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\V1\Admin\SaveCategoryRequest;
use App\Http\Resources\CategoryResource;
use App\Models\Category;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class CategoryController extends Controller
{
    public function index(): JsonResponse
    {
        $categories = Category::withCount('products')->orderBy('name')->paginate(25);
        return response()->json(['success' => true, 'data' => CategoryResource::collection($categories->items()), 'meta' => [
            'current_page' => $categories->currentPage(), 'last_page' => $categories->lastPage(),
            'per_page' => $categories->perPage(), 'total' => $categories->total(),
        ]]);
    }

    public function store(SaveCategoryRequest $request): JsonResponse
    {
        $data = $request->validated();
        $category = Category::create($data + ['slug' => $this->uniqueSlug($data['name'])]);
        return response()->json(['success' => true, 'message' => 'Category created.', 'data' => new CategoryResource($category)], 201);
    }

    public function show(Category $category): JsonResponse
    {
        $category->loadCount('products');
        return response()->json(['success' => true, 'data' => new CategoryResource($category)]);
    }

    public function update(SaveCategoryRequest $request, Category $category): JsonResponse
    {
        $data = $request->validated();
        if (isset($data['name']) && $data['name'] !== $category->name) {
            $data['slug'] = $this->uniqueSlug($data['name'], $category->id);
        }
        $category->update($data);
        return response()->json(['success' => true, 'message' => 'Category updated.', 'data' => new CategoryResource($category->refresh())]);
    }

    public function destroy(Category $category): JsonResponse
    {
        if ($category->products()->exists()) {
            throw ValidationException::withMessages(['category' => ['This category is assigned to products and cannot be deleted.']]);
        }
        $category->delete();
        return response()->json(['success' => true, 'message' => 'Category deleted.']);
    }

    private function uniqueSlug(string $name, ?int $ignoreId = null): string
    {
        $base = Str::slug($name) ?: 'category';
        $slug = $base;
        $suffix = 2;
        while (Category::where('slug', $slug)->when($ignoreId, fn ($query) => $query->whereKeyNot($ignoreId))->exists()) {
            $slug = $base.'-'.$suffix++;
        }
        return $slug;
    }
}
