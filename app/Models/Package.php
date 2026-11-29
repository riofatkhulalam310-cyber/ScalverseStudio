<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Package extends Model
{
    public const AVAILABILITY_READY = 'ready_stock';
    public const AVAILABILITY_PREORDER = 'pre_order';

    protected $fillable = [
        'category_id',
        'name',
        'slug',
        'sku',
        'package_type',
        'description',
        'image_url',
        'price',
        'compare_at_price',
        'stock',
        'availability_status',
        'preorder_estimate',
        'is_featured',
        'is_active',
    ];

    protected function casts(): array
    {
        return [
            'price' => 'decimal:2',
            'compare_at_price' => 'decimal:2',
            'is_featured' => 'boolean',
            'is_active' => 'boolean',
        ];
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function components(): HasMany
    {
        return $this->hasMany(PackageComponent::class);
    }
}
