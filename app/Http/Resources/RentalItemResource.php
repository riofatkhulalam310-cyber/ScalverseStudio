<?php

namespace App\Http\Resources;

use App\Services\RentalAvailabilityService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RentalItemResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $today = now()->toDateString();
        $availableToday = app(RentalAvailabilityService::class)
            ->availableUnits($this->resource, $today, $today);

        return [
            'id' => $this->id,
            'category_id' => $this->category_id,
            'name' => $this->name,
            'slug' => $this->slug,
            'sku' => $this->sku,
            'series' => $this->series,
            'scale' => $this->scale,
            'description' => $this->description,
            'image_url' => $this->image_url,
            'daily_rate' => (float) $this->daily_rate,
            'deposit_amount' => (float) $this->deposit_amount,
            'total_units' => (int) $this->total_units,
            'available_units_today' => $availableToday,
            'is_featured' => (bool) $this->is_featured,
            'is_active' => (bool) $this->is_active,
            'category' => $this->whenLoaded('category', fn () => $this->category ? new CategoryResource($this->category) : null),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
