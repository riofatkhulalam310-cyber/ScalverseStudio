import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import '../models/product_model.dart';

class DominantIntentModel {
  final String? category;
  final String? categorySlug;
  final List<String> lastKeywords;
  final bool isColdStart;
  final int interactionsAnalyzed;

  const DominantIntentModel({
    this.category,
    this.categorySlug,
    this.lastKeywords = const [],
    this.isColdStart = true,
    this.interactionsAnalyzed = 0,
  });

  factory DominantIntentModel.fromJson(Map<String, dynamic> json) {
    final kw = (json['last_keywords'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    return DominantIntentModel(
      category: json['category']?.toString(),
      categorySlug: json['category_slug']?.toString(),
      lastKeywords: kw,
      isColdStart: json['is_cold_start'] == true,
      interactionsAnalyzed:
          int.tryParse(json['interactions_analyzed']?.toString() ?? '0') ?? 0,
    );
  }
}

class FypFeedResult {
  final DominantIntentModel dominantIntent;
  final List<ProductModel> products;
  final int currentPage;
  final int lastPage;
  final int total;

  const FypFeedResult({
    required this.dominantIntent,
    required this.products,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });
}

class RecommendationRepository {
  static const _sessionKey = 'scaleverse_guest_session_id';

  final ApiClient apiClient;
  String? _cachedSessionId;

  RecommendationRepository({required this.apiClient});

  Future<String> getOrCreateSessionId() async {
    if (_cachedSessionId != null && _cachedSessionId!.isNotEmpty) {
      return _cachedSessionId!;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_sessionKey);
      if (existing != null && existing.isNotEmpty) {
        _cachedSessionId = existing;
        return existing;
      }
      final rnd = Random().nextInt(900000) + 100000;
      final generated = 'guest_${DateTime.now().millisecondsSinceEpoch}_$rnd';
      await prefs.setString(_sessionKey, generated);
      _cachedSessionId = generated;
      return generated;
    } catch (_) {
      final fallback = 'guest_${DateTime.now().millisecondsSinceEpoch}';
      _cachedSessionId = fallback;
      return fallback;
    }
  }

  Future<void> trackInteraction({
    required String eventType,
    int? productId,
    int? categoryId,
    String? searchQuery,
  }) async {
    try {
      final sid = await getOrCreateSessionId();
      await apiClient.post('/interactions', body: {
        'event_type': eventType,
        'session_id': sid,
        'product_id': ?productId,
        'category_id': ?categoryId,
        if (searchQuery != null && searchQuery.trim().isNotEmpty)
          'search_query': searchQuery.trim(),
      });
    } catch (_) {
      // Never block UI navigation on telemetry calls
    }
  }

  Future<FypFeedResult> getFypFeed({int page = 1, int limit = 12}) async {
    final sid = await getOrCreateSessionId();
    final response = await apiClient.get(
      '/recommendations/fyp?session_id=${Uri.encodeQueryComponent(sid)}&page=$page&limit=$limit',
    );
    final intent = DominantIntentModel.fromJson(
      (response['dominant_intent'] as Map<String, dynamic>?) ?? {},
    );
    final meta = (response['meta'] as Map<String, dynamic>?) ?? {};
    final list = (response['data'] as List<dynamic>?) ?? [];

    return FypFeedResult(
      dominantIntent: intent,
      products: list
          .whereType<Map<String, dynamic>>()
          .map(ProductModel.fromJson)
          .toList(),
      currentPage: int.tryParse(meta['current_page']?.toString() ?? '$page') ?? page,
      lastPage: int.tryParse(meta['last_page']?.toString() ?? '1') ?? 1,
      total: int.tryParse(meta['total']?.toString() ?? '${list.length}') ?? list.length,
    );
  }
}
