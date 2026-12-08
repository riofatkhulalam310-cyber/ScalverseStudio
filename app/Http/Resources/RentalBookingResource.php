<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class RentalBookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'booking_number' => $this->booking_number,
            'quantity' => (int) $this->quantity,
            'start_date' => $this->start_date?->toDateString(),
            'end_date' => $this->end_date?->toDateString(),
            'duration_days' => (int) $this->duration_days,
            'daily_rate' => (float) $this->daily_rate,
            'deposit_amount' => (float) $this->deposit_amount,
            'total_cost' => (float) $this->total_cost,
            'payment_method' => $this->payment_method ?? 'qris',
            'payment_status' => $this->payment_status ?? 'pending',
            'payment_reference' => $this->payment_reference,
            'payment_confirmed_at' => $this->payment_confirmed_at?->toIso8601String(),
            'payment_proof_image' => $this->payment_proof_image,
            'status' => $this->status,
            'customer_name' => $this->customer_name,
            'customer_phone' => $this->customer_phone,
            'shipping_address' => $this->shipping_address,
            'notes' => $this->notes,
            'admin_notes' => $this->admin_notes,
            'confirmed_at' => $this->confirmed_at?->toIso8601String(),
            'returned_at' => $this->returned_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
            'customer' => $this->whenLoaded('user', fn () => $this->user ? [
                'id' => $this->user->id,
                'name' => $this->user->name,
                'email' => $this->user->email,
            ] : null),
            'rental_item' => $this->whenLoaded('rentalItem', fn () => $this->rentalItem ? [
                'id' => $this->rentalItem->id,
                'name' => $this->rentalItem->name,
                'slug' => $this->rentalItem->slug,
                'sku' => $this->rentalItem->sku,
                'scale' => $this->rentalItem->scale,
                'image_url' => $this->rentalItem->image_url,
            ] : null),
        ];
    }
}
