<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class UserInteraction extends Model
{
    public $timestamps = false;

    public const EVENT_SEARCH = 'search';
    public const EVENT_VIEW = 'view';
    public const EVENT_CART = 'cart';
    public const EVENT_PURCHASE = 'purchase';

    protected $fillable = [
        'user_id',
        'session_id',
        'product_id',
        'category_id',
        'search_query',
        'event_type',
        'created_at',
    ];

    protected function casts(): array
    {
        return [
            'created_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function product(): BelongsTo
    {
        return $this->belongsTo(Product::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }
}
