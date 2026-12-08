<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RentalBooking extends Model
{
    public const STATUS_PENDING = 'pending';
    public const STATUS_CONFIRMED = 'confirmed';
    public const STATUS_ACTIVE = 'active';
    public const STATUS_RETURNED = 'returned';
    public const STATUS_CANCELLED = 'cancelled';

    public const ACTIVE_STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_CONFIRMED,
        self::STATUS_ACTIVE,
    ];

    protected $fillable = [
        'booking_number',
        'user_id',
        'rental_item_id',
        'quantity',
        'start_date',
        'end_date',
        'duration_days',
        'daily_rate',
        'deposit_amount',
        'total_cost',
        'payment_method',
        'payment_status',
        'payment_reference',
        'payment_confirmed_at',
        'payment_proof_image',
        'status',
        'customer_name',
        'customer_phone',
        'shipping_address',
        'notes',
        'admin_notes',
        'confirmed_at',
        'returned_at',
    ];

    protected function casts(): array
    {
        return [
            'start_date' => 'date',
            'end_date' => 'date',
            'daily_rate' => 'decimal:2',
            'deposit_amount' => 'decimal:2',
            'total_cost' => 'decimal:2',
            'payment_confirmed_at' => 'datetime',
            'confirmed_at' => 'datetime',
            'returned_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function rentalItem(): BelongsTo
    {
        return $this->belongsTo(RentalItem::class);
    }
}
