<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProductResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $primaryImage = $this->whenLoaded('images', function () {
            return $this->images->where('is_primary', true)->first()?->image_url
                ?? $this->images->first()?->image_url;
        });

        $price = (float) $this->price;
        $compareAt = $this->compare_at_price !== null ? (float) $this->compare_at_price : null;
        $discountPercent = ($compareAt !== null && $compareAt > $price && $compareAt > 0)
            ? (int) round((($compareAt - $price) / $compareAt) * 100)
            : null;

        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'sub_category' => $this->sub_category,
            'name' => $this->name,
            'slug' => $this->slug,
            'sku' => $this->sku,
            'series' => $this->series,
            'manufacturer' => $this->manufacturer,
            'scale' => $this->scale,
            'product_type' => $this->product_type ?? 'anime_figure',
            'tags' => $this->tags ?? [],
            'description' => $this->description,
            'price' => $price,
            'compare_at_price' => $compareAt,
            'discount_percent' => $discountPercent,
            'stock' => (int) $this->stock,
            'sales_count' => (int) ($this->sales_count ?? 0),
            'low_stock_threshold' => (int) ($this->low_stock_threshold ?? 5),
            'is_featured' => (bool) $this->is_featured,
            'is_active' => (bool) $this->is_active,
            'is_low_stock' => $this->stock <= ($this->low_stock_threshold ?? 5),
            'primary_image_url' => $primaryImage,
            'images' => $this->whenLoaded('images', fn () => $this->images->map(fn ($img) => [
                'id' => $img->id,
                'image_url' => $img->image_url,
                'is_primary' => (bool) $img->is_primary,
            ])),
            'category' => $this->whenLoaded('category', fn () => $this->category ? new CategoryResource($this->category) : null),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
