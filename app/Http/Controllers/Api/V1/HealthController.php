<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;

class HealthController extends Controller
{
    public function __invoke(): JsonResponse
    {
        return response()->json([
            'success' => true,
            'message' => 'Scaleverse Studio API is operational.',
            'data' => [
                'app' => config('app.name', 'Scaleverse Studio'),
                'tagline' => 'Collect Your Universe.',
                'api_version' => 'v1',
                'timestamp' => now()->toIso8601String(),
            ],
        ]);
    }
}
