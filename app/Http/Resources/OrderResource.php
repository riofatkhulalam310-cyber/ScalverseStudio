<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class OrderResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'order_number' => $this->order_number,
            'customer_name' => $this->customer_name ?? $this->user?->name,
            'customer_email' => $this->customer_email ?? $this->user?->email,
            'customer_phone' => $this->customer_phone,
            'shipping_address' => $this->shipping_address,
            'shipping_city' => $this->shipping_city,
            'shipping_province' => $this->shipping_province,
            'shipping_postal_code' => $this->shipping_postal_code,
            'shipping_courier' => $this->shipping_courier,
            'shipping_service' => $this->shipping_service,
            'tracking_number' => $this->tracking_number,
            'shipped_at' => $this->shipped_at?->toIso8601String(),
            'payment_method' => $this->payment_method ?? 'bank_transfer',
            'payment_status' => $this->payment_status,
            'payment_reference' => $this->payment_reference,
            'payment_confirmed_at' => $this->payment_confirmed_at?->toIso8601String(),
            'payment_proof_image' => $this->payment_proof_image,
            'status' => $this->status,
            'subtotal' => (float) ($this->subtotal > 0 ? $this->subtotal : $this->total_amount),
            'coupon_code' => $this->coupon_code,
            'discount_amount' => (float) ($this->discount_amount ?? 0),
            'shipping_cost' => (float) ($this->shipping_cost ?? 0),
            'total_amount' => (float) $this->total_amount,
            'notes' => $this->notes,
            'item_count' => $this->whenLoaded('items', fn () => (int) $this->items->sum('quantity')),
            'items' => $this->whenLoaded('items', fn () => $this->items->map(fn ($item) => [
                'id' => $item->id,
                'item_type' => $item->item_type ?? 'product',
                'product_id' => $item->product_id,
                'package_id' => $item->package_id,
                'product_name' => $item->product_name,
                'product_sku' => $item->product_sku,
                'quantity' => (int) $item->quantity,
                'unit_price' => (float) $item->unit_price,
                'subtotal' => (float) $item->subtotal,
            ])),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
