<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PackageResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $price = (float) $this->price;
        $compareAt = $this->compare_at_price !== null ? (float) $this->compare_at_price : null;
        $discountPercent = ($compareAt !== null && $compareAt > $price && $compareAt > 0)
            ? (int) round((($compareAt - $price) / $compareAt) * 100)
            : null;

        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'name' => $this->name,
            'slug' => $this->slug,
            'sku' => $this->sku,
            'package_type' => $this->package_type,
            'description' => $this->description,
            'image_url' => $this->image_url,
            'price' => $price,
            'compare_at_price' => $compareAt,
            'discount_percent' => $discountPercent,
            'stock' => (int) $this->stock,
            'availability_status' => $this->availability_status,
            'preorder_estimate' => $this->preorder_estimate,
            'is_featured' => (bool) $this->is_featured,
            'is_active' => (bool) $this->is_active,
            'category' => $this->whenLoaded('category', fn () => $this->category ? new CategoryResource($this->category) : null),
            'components' => $this->whenLoaded('components', fn () => $this->components->map(fn ($component) => [
                'id' => $component->id,
                'product_id' => $component->product_id,
                'component_name' => $component->component_name,
                'component_type' => $component->component_type,
                'quantity' => (int) $component->quantity,
            ])),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
