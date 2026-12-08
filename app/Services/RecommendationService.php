<?php

namespace App\Services;

use App\Http\Resources\ProductResource;
use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use App\Models\UserInteraction;
use Illuminate\Support\Carbon;

class RecommendationService
{
    public const EVENT_WEIGHTS = [
        'purchase' => 5.0,
        'cart' => 4.0,
        'search' => 3.0,
        'view' => 2.0,
    ];

    public const LAMBDA = 0.05;

    public const COMPLEMENTARY_CATEGORY_SLUGS = [
        'scale-figures' => ['miniature-diorama', 'merchandise', 'custom-miniature'],
        'action-figures' => ['miniature-diorama', 'custom-miniature', 'merchandise'],
        'nendoroid' => ['miniature-diorama', 'merchandise', 'scale-figures'],
        'diecast' => ['miniature-diorama', 'merchandise', 'action-figures'],
        'miniature-diorama' => ['scale-figures', 'action-figures', 'merchandise'],
        'custom-miniature' => ['miniature-diorama', 'scale-figures', 'merchandise'],
        'merchandise' => ['scale-figures', 'miniature-diorama', 'nendoroid'],
    ];

    public function track(array $data, ?User $authUser = null): UserInteraction
    {
        $rawUserId = $data['user_id'] ?? null;
        $resolvedUserId = $authUser?->id ?? (is_numeric($rawUserId) ? (int) $rawUserId : null);

        $sessionId = $data['session_id'] ?? null;
        if (! $sessionId && $rawUserId !== null && ! is_numeric($rawUserId)) {
            $sessionId = (string) $rawUserId;
        }

        $productId = ! empty($data['product_id']) ? (int) $data['product_id'] : null;
        $categoryId = ! empty($data['category_id']) ? (int) $data['category_id'] : null;

        if ($productId && ! $categoryId) {
            $categoryId = Product::where('id', $productId)->value('category_id');
        }

        $searchQuery = isset($data['search_query']) ? trim((string) $data['search_query']) : null;
        if ($searchQuery === '') {
            $searchQuery = null;
        }

        if (! $categoryId && $searchQuery) {
            $matchedProduct = $this->inferProductFromQuery($searchQuery);
            if ($matchedProduct) {
                $categoryId = $matchedProduct->category_id;
            }
        }

        return UserInteraction::create([
            'user_id' => $resolvedUserId,
            'session_id' => $sessionId,
            'product_id' => $productId,
            'category_id' => $categoryId,
            'search_query' => $searchQuery,
            'event_type' => $data['event_type'],
            'created_at' => $data['created_at'] ?? now(),
        ]);
    }

    public function mergeGuestInteractions(?string $sessionId, int $userId): int
    {
        $sid = trim((string) $sessionId);
        if ($sid === '') {
            return 0;
        }

        return UserInteraction::where('session_id', $sid)
            ->whereNull('user_id')
            ->update(['user_id' => $userId]);
    }

    public function getFypFeed(?int $userId, ?string $sessionId, int $page = 1, int $limit = 20): array
    {
        $page = max(1, $page);
        $limit = max(1, min(50, $limit));

        $interactions = collect();
        if ($userId || ($sessionId && trim($sessionId) !== '')) {
            $interactions = UserInteraction::with(['product', 'category'])
                ->where(function ($q) use ($userId, $sessionId) {
                    if ($userId) {
                        $q->where('user_id', $userId);
                    }
                    if ($sessionId && trim($sessionId) !== '') {
                        if ($userId) {
                            $q->orWhere('session_id', trim($sessionId));
                        } else {
                            $q->where('session_id', trim($sessionId));
                        }
                    }
                })
                ->orderByDesc('created_at')
                ->orderByDesc('id')
                ->limit(20)
                ->get();
        }

        // Filter out-of-stock products strictly BEFORE scoring
        $candidates = Product::with(['category', 'images'])
            ->withAvg('reviews', 'rating')
            ->where('is_active', true)
            ->where('stock', '>', 0)
            ->get();

        // Cold Start Fallback
        if ($interactions->isEmpty()) {
            $sorted = $candidates->sortByDesc(function (Product $p) {
                $rating = (float) ($p->reviews_avg_rating ?? 0);
                return ($p->sales_count * 1.0) + ($p->is_featured ? 30.0 : 0.0) + ($rating * 10.0);
            })->values();

            $total = $sorted->count();
            $slice = $sorted->slice(($page - 1) * $limit, $limit)->values();
            $data = $slice->map(fn (Product $p) => $this->formatFypItem(
                $p,
                round(min(5.0, log10(max(1, $p->sales_count + 1)) * 1.5), 2),
                'trending_popular',
                'discovery'
            ))->values()->all();

            return [
                'dominant_intent' => [
                    'category' => null,
                    'category_slug' => null,
                    'last_keywords' => [],
                    'is_cold_start' => true,
                    'interactions_analyzed' => 0,
                ],
                'meta' => [
                    'current_page' => $page,
                    'last_page' => max(1, (int) ceil($total / $limit)),
                    'per_page' => $limit,
                    'total' => $total,
                ],
                'data' => $data,
            ];
        }

        // Determine Dominant Category & Recent Keywords
        $now = now();
        $categoryScores = [];
        $categoryModels = [];
        $lastKeywords = [];

        foreach ($interactions as $h) {
            $wEvent = self::EVENT_WEIGHTS[$h->event_type] ?? 1.0;
            $createdAt = $h->created_at instanceof Carbon ? $h->created_at : Carbon::parse($h->created_at);
            $deltaHours = max(0.0, $createdAt->diffInSeconds($now, false) / 3600.0);
            if ($createdAt->isFuture()) {
                $deltaHours = 0.0;
            }
            $wTime = exp(-self::LAMBDA * $deltaHours);

            $catId = $h->category_id ?? $h->product?->category_id;
            if ($catId) {
                $categoryScores[$catId] = ($categoryScores[$catId] ?? 0.0) + ($wEvent * $wTime);
                if ($h->category) {
                    $categoryModels[$catId] = $h->category;
                } elseif ($h->product?->category) {
                    $categoryModels[$catId] = $h->product->category;
                }
            }

            if ($h->search_query && count($lastKeywords) < 5) {
                $q = strtolower(trim($h->search_query));
                if ($q !== '' && ! in_array($q, $lastKeywords, true)) {
                    $lastKeywords[] = $q;
                }
            }
        }

        arsort($categoryScores);
        $dominantCategoryId = ! empty($categoryScores) ? (int) array_key_first($categoryScores) : null;
        $dominantCategory = $dominantCategoryId
            ? ($categoryModels[$dominantCategoryId] ?? Category::find($dominantCategoryId))
            : null;
        $dominantSlug = $dominantCategory?->slug;

        // Score every in-stock candidate product
        $scored = $candidates->map(function (Product $p) use ($interactions, $now) {
            $pTags = $this->productTokens($p);
            $pPrice = (float) $p->price;
            $score = 0.0;
            $bestContrib = -1.0;
            $bestEvent = 'view';
            $hasKeywordMatch = false;

            foreach ($interactions as $h) {
                $wEvent = self::EVENT_WEIGHTS[$h->event_type] ?? 1.0;
                $createdAt = $h->created_at instanceof Carbon ? $h->created_at : Carbon::parse($h->created_at);
                $deltaHours = max(0.0, $createdAt->diffInSeconds($now, false) / 3600.0);
                if ($createdAt->isFuture()) {
                    $deltaHours = 0.0;
                }
                $wTime = exp(-self::LAMBDA * $deltaHours);

                $sim = 0.0;
                $hProd = $h->product;
                $hCatId = $h->category_id ?? $hProd?->category_id;

                // 1. Exact Sub-category match: +3.0
                if ($hProd && $hProd->sub_category && $p->sub_category && $hProd->sub_category === $p->sub_category) {
                    $sim += 3.0;
                }

                // 2. Parent Category match: +2.0
                if ($hCatId && (int) $p->category_id === (int) $hCatId) {
                    $sim += 2.0;
                }

                // 3. Keyword / Tag overlap: +1.5 per matching keyword
                $hTokens = $this->interactionTokens($h);
                if (! empty($hTokens)) {
                    $overlap = count(array_intersect($pTags, $hTokens));
                    if ($overlap > 0) {
                        $sim += 1.5 * $overlap;
                        if ($h->event_type === 'search') {
                            $hasKeywordMatch = true;
                        }
                    }
                }

                // 4. Price Range Proximity (+-30%): +1.0
                if ($hProd && (float) $hProd->price > 0) {
                    $hPrice = (float) $hProd->price;
                    if (abs($pPrice - $hPrice) <= 0.30 * $hPrice) {
                        $sim += 1.0;
                    }
                }

                $contrib = $wEvent * $wTime * $sim;
                $score += $contrib;
                if ($contrib > $bestContrib && $sim > 0) {
                    $bestContrib = $contrib;
                    $bestEvent = $h->event_type;
                }
            }

            $avgRating = (float) ($p->reviews_avg_rating ?? 4.5);
            $popularityBoost = min(1.5, log10(max(1, $p->sales_count + 1)) * 0.45 + ($avgRating / 5.0) * 0.45);
            $score += $popularityBoost;

            $matchReason = match ($bestEvent) {
                'purchase' => 'recent_purchase_category',
                'cart' => 'recent_cart_interest',
                'search' => 'recent_search_match',
                default => 'recent_view_similarity',
            };

            return [
                'product' => $p,
                'score' => round($score, 2),
                'match_reason' => $matchReason,
                'has_keyword_match' => $hasKeywordMatch,
            ];
        });

        // 70 / 20 / 10 Feed Blending
        $complementarySlugs = self::COMPLEMENTARY_CATEGORY_SLUGS[$dominantSlug] ?? ['miniature-diorama', 'merchandise'];

        $dominantPool = $scored->filter(function ($entry) use ($dominantCategoryId) {
            return ($dominantCategoryId && (int) $entry['product']->category_id === $dominantCategoryId)
                || $entry['has_keyword_match'];
        })->sortByDesc('score')->values();

        $dominantIds = $dominantPool->pluck('product.id')->all();

        $complementaryPool = $scored->filter(function ($entry) use ($dominantIds, $complementarySlugs) {
            if (in_array($entry['product']->id, $dominantIds, true)) {
                return false;
            }
            return in_array($entry['product']->category?->slug, $complementarySlugs, true);
        })->sortByDesc('score')->values();

        $usedIds = array_merge($dominantIds, $complementaryPool->pluck('product.id')->all());

        $discoveryPool = $scored->filter(function ($entry) use ($usedIds) {
            return ! in_array($entry['product']->id, $usedIds, true);
        })->sortByDesc(fn ($entry) => $entry['product']->sales_count * 100 + $entry['score'])->values();

        $blended = $this->blendPools($dominantPool->all(), $complementaryPool->all(), $discoveryPool->all(), $limit);

        $total = count($blended);
        $slice = array_slice($blended, ($page - 1) * $limit, $limit);

        return [
            'dominant_intent' => [
                'category' => $dominantCategory?->name,
                'category_slug' => $dominantSlug,
                'last_keywords' => $lastKeywords,
                'is_cold_start' => false,
                'interactions_analyzed' => $interactions->count(),
            ],
            'meta' => [
                'current_page' => $page,
                'last_page' => max(1, (int) ceil($total / $limit)),
                'per_page' => $limit,
                'total' => $total,
            ],
            'data' => $slice,
        ];
    }

    private function blendPools(array $dominant, array $complementary, array $discovery, int $pageSize): array
    {
        $out = [];
        $di = 0;
        $ci = 0;
        $xi = 0;
        $dTarget = max(1, (int) round($pageSize * 0.70));
        $cTarget = max(1, (int) round($pageSize * 0.20));
        $xTarget = max(1, $pageSize - $dTarget - $cTarget);

        while ($di < count($dominant) || $ci < count($complementary) || $xi < count($discovery)) {
            $pageItems = [];

            for ($k = 0; $k < $dTarget && $di < count($dominant); $k++) {
                $e = $dominant[$di++];
                $pageItems[] = $this->formatFypItem($e['product'], $e['score'], $e['match_reason'], 'dominant');
            }
            for ($k = 0; $k < $cTarget && $ci < count($complementary); $k++) {
                $e = $complementary[$ci++];
                $pageItems[] = $this->formatFypItem($e['product'], $e['score'], 'complementary_cross_sell', 'complementary');
            }
            for ($k = 0; $k < $xTarget && $xi < count($discovery); $k++) {
                $e = $discovery[$xi++];
                $pageItems[] = $this->formatFypItem($e['product'], $e['score'], 'global_discovery', 'discovery');
            }

            // Backfill remaining slots in this window if one pool was exhausted
            while (count($pageItems) < $pageSize) {
                if ($di < count($dominant)) {
                    $e = $dominant[$di++];
                    $pageItems[] = $this->formatFypItem($e['product'], $e['score'], $e['match_reason'], 'dominant');
                } elseif ($ci < count($complementary)) {
                    $e = $complementary[$ci++];
                    $pageItems[] = $this->formatFypItem($e['product'], $e['score'], 'complementary_cross_sell', 'complementary');
                } elseif ($xi < count($discovery)) {
                    $e = $discovery[$xi++];
                    $pageItems[] = $this->formatFypItem($e['product'], $e['score'], 'global_discovery', 'discovery');
                } else {
                    break;
                }
            }

            if (empty($pageItems)) {
                break;
            }
            array_push($out, ...$pageItems);
        }

        return $out;
    }

    private function formatFypItem(Product $product, float $score, string $matchReason, string $blendBucket): array
    {
        $base = (new ProductResource($product))->toArray(request());
        $base['product_id'] = $product->id;
        $base['title'] = $product->name;
        $base['relevance_score'] = $score;
        $base['match_reason'] = $matchReason;
        $base['blend_bucket'] = $blendBucket;

        return $base;
    }

    private function productTokens(Product $product): array
    {
        $tokens = [];
        foreach (($product->tags ?? []) as $tag) {
            foreach (preg_split('/[\s,\/\-]+/', strtolower((string) $tag), -1, PREG_SPLIT_NO_EMPTY) as $w) {
                if (strlen($w) >= 2) {
                    $tokens[] = $w;
                }
            }
        }
        $text = strtolower(implode(' ', array_filter([
            $product->name,
            $product->series,
            $product->manufacturer,
            $product->sub_category,
            $product->category?->name,
        ])));
        foreach (preg_split('/[\s,\/\-—]+/', $text, -1, PREG_SPLIT_NO_EMPTY) as $w) {
            if (strlen($w) >= 2) {
                $tokens[] = $w;
            }
        }

        return array_values(array_unique($tokens));
    }

    private function interactionTokens(UserInteraction $interaction): array
    {
        $tokens = [];
        if ($interaction->search_query) {
            foreach (preg_split('/[\s,\/\-]+/', strtolower($interaction->search_query), -1, PREG_SPLIT_NO_EMPTY) as $w) {
                if (strlen($w) >= 2) {
                    $tokens[] = $w;
                }
            }
        }
        if ($interaction->product) {
            foreach (($interaction->product->tags ?? []) as $tag) {
                foreach (preg_split('/[\s,\/\-]+/', strtolower((string) $tag), -1, PREG_SPLIT_NO_EMPTY) as $w) {
                    if (strlen($w) >= 2) {
                        $tokens[] = $w;
                    }
                }
            }
        }

        return array_values(array_unique($tokens));
    }

    private function inferProductFromQuery(string $query): ?Product
    {
        $q = strtolower(trim($query));
        if ($q === '') {
            return null;
        }

        return Product::where('is_active', true)
            ->where(function ($sub) use ($q) {
                $sub->whereRaw('LOWER(name) LIKE ?', ["%{$q}%"])
                    ->orWhereRaw('LOWER(series) LIKE ?', ["%{$q}%"]);
            })
            ->orderByDesc('sales_count')
            ->first();
    }
}
