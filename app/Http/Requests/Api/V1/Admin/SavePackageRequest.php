<?php

namespace App\Http\Requests\Api\V1\Admin;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class SavePackageRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->isAdmin() ?? false;
    }

    public function rules(): array
    {
        $package = $this->route('package');

        return [
            'category_id' => ['nullable', 'integer', 'exists:categories,id'],
            'name' => ['required', 'string', 'max:255'],
            'sku' => ['required', 'string', 'max:80', Rule::unique('packages', 'sku')->ignore($package?->id)],
            'package_type' => ['required', 'string', 'in:character_diorama,figure_room_set,superhero_city,character_display_base,custom_bundle'],
            'description' => ['nullable', 'string'],
            'image_url' => ['nullable', 'string', 'max:500'],
            'price' => ['required', 'numeric', 'min:0'],
            'compare_at_price' => ['nullable', 'numeric', 'min:0'],
            'stock' => ['required', 'integer', 'min:0'],
            'availability_status' => ['required', 'in:ready_stock,pre_order'],
            'preorder_estimate' => ['nullable', 'string', 'max:100'],
            'is_featured' => ['sometimes', 'boolean'],
            'is_active' => ['sometimes', 'boolean'],
            'components' => ['required', 'array', 'min:1'],
            'components.*.product_id' => ['nullable', 'integer', 'exists:products,id'],
            'components.*.component_name' => ['required', 'string', 'max:255'],
            'components.*.component_type' => ['required', 'string', 'max:60'],
            'components.*.quantity' => ['required', 'integer', 'min:1'],
        ];
    }
}
