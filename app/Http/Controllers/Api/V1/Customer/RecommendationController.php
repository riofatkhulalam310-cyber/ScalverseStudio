<?php

namespace App\Http\Controllers\Api\V1\Customer;

use App\Http\Controllers\Controller;
use App\Services\RecommendationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class RecommendationController extends Controller
{
    public function __construct(private readonly RecommendationService $recommendations)
    {
    }

    public function track(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'event_type' => ['required', 'string', 'in:search,view,cart,purchase'],
            'product_id' => ['nullable', 'integer', 'exists:products,id'],
            'category_id' => ['nullable', 'integer', 'exists:categories,id'],
            'search_query' => ['nullable', 'string', 'max:255'],
            'user_id' => ['nullable'],
            'session_id' => ['nullable', 'string', 'max:100'],
        ]);

        if (empty($validated['session_id']) && $request->header('X-Device-Id')) {
            $validated['session_id'] = (string) $request->header('X-Device-Id');
        }

        $interaction = $this->recommendations->track($validated, $request->user('sanctum'));

        return response()->json([
            'success' => true,
            'message' => 'Interaction recorded.',
            'data' => [
                'id' => $interaction->id,
                'event_type' => $interaction->event_type,
                'product_id' => $interaction->product_id,
                'category_id' => $interaction->category_id,
                'search_query' => $interaction->search_query,
            ],
        ], 201);
    }

    public function fyp(Request $request): JsonResponse
    {
        $authUser = $request->user('sanctum');
        $rawUserId = $request->query('user_id');

        $userId = $authUser?->id ?? (is_numeric($rawUserId) ? (int) $rawUserId : null);
        $sessionId = $request->query('session_id') ?? $request->header('X-Device-Id');
        if (! $sessionId && $rawUserId !== null && ! is_numeric($rawUserId)) {
            $sessionId = (string) $rawUserId;
        }

        $page = max(1, (int) $request->query('page', 1));
        $limit = max(1, min(50, (int) $request->query('limit', 20)));

        $result = $this->recommendations->getFypFeed($userId, $sessionId ? (string) $sessionId : null, $page, $limit);

        return response()->json([
            'success' => true,
            'status' => 'success',
            'dominant_intent' => $result['dominant_intent'],
            'meta' => $result['meta'],
            'data' => $result['data'],
        ]);
    }
}
