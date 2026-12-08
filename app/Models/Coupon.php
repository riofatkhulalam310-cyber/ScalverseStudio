<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Coupon extends Model
{
    protected $fillable = [
        'code',
        'title',
        'discount_type',
        'discount_value',
        'min_order_amount',
        'max_discount_amount',
        'usage_limit',
        'used_count',
        'is_active',
        'expires_at',
    ];

    protected function casts(): array
    {
        return [
            'discount_value' => 'decimal:2',
            'min_order_amount' => 'decimal:2',
            'max_discount_amount' => 'decimal:2',
            'is_active' => 'boolean',
            'expires_at' => 'datetime',
        ];
    }

    public function computeDiscount(float $subtotal): float
    {
        if ($this->discount_type === 'percent') {
            $raw = round($subtotal * ((float) $this->discount_value / 100), 2);
            if ($this->max_discount_amount !== null) {
                return min($raw, (float) $this->max_discount_amount);
            }
            return min($raw, $subtotal);
        }

        return min((float) $this->discount_value, $subtotal);
    }
}
