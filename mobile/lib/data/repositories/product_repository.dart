import '../../core/network/api_client.dart';
import '../models/package_model.dart';
import '../models/product_model.dart';
import '../models/rental_model.dart';

class HomeFeedData {
  final List<ProductModel> featuredProducts;
  final List<ProductModel> newArrivals;
  final List<ProductModel> popularProducts;
  final List<CategoryModel> categories;
  final List<RentalItemModel> featuredRentals;
  final List<PackageModel> featuredPackages;
  final Map<String, dynamic> stats;

  const HomeFeedData({
    required this.featuredProducts,
    required this.newArrivals,
    required this.popularProducts,
    required this.categories,
    required this.featuredRentals,
    required this.featuredPackages,
    required this.stats,
  });

  factory HomeFeedData.fromJson(Map<String, dynamic> json) {
    return HomeFeedData(
      featuredProducts: (json['featured_products'] as List<dynamic>? ?? [])
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      newArrivals: (json['new_arrivals'] as List<dynamic>? ?? [])
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      popularProducts: (json['popular_products'] as List<dynamic>? ?? [])
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      categories: (json['categories'] as List<dynamic>? ?? [])
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      featuredRentals: (json['featured_rentals'] as List<dynamic>? ?? [])
          .map((e) => RentalItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      featuredPackages: (json['featured_packages'] as List<dynamic>? ?? [])
          .map((e) => PackageModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      stats: (json['stats'] as Map<String, dynamic>?) ?? {},
    );
  }
}

class ProductRepository {
  final ApiClient apiClient;

  ProductRepository({required this.apiClient});

  Future<HomeFeedData> getHome() async {
    final response = await apiClient.get('/catalog/home');
    return HomeFeedData.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<List<CategoryModel>> getCategories() async {
    final response = await apiClient.get('/catalog/categories');
    final data = response['data'] as List<dynamic>;
    return data
        .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ProductModel>> getFeatured() async {
    final response = await apiClient.get('/catalog/products/featured');
    final data = response['data'] as List<dynamic>;
    return data
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ProductListResult> getProducts({
    String? search,
    String? categorySlug,
    String? scale,
    String? productType,
    bool inStockOnly = false,
    double? minPrice,
    double? maxPrice,
    String sort = 'newest',
    int page = 1,
    int perPage = 12,
  }) async {
    final params = <String, String>{
      'sort': sort,
      'page': page.toString(),
      'per_page': perPage.toString(),
      if (search != null && search.isNotEmpty) 'search': search,
      if (categorySlug != null && categorySlug.isNotEmpty) 'category': categorySlug,
      if (scale != null && scale.isNotEmpty) 'scale': scale,
      if (productType != null && productType.isNotEmpty) 'product_type': productType,
      if (inStockOnly) 'in_stock': '1',
      if (minPrice != null) 'min_price': minPrice.toString(),
      if (maxPrice != null) 'max_price': maxPrice.toString(),
    };

    final queryString = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final response = await apiClient.get('/catalog/products?$queryString');

    final data = response['data'] as List<dynamic>;
    final meta = response['meta'] as Map<String, dynamic>;

    return ProductListResult(
      products: data
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      currentPage: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
      total: meta['total'] as int,
    );
  }

  Future<ProductModel> getProduct(String slug) async {
    final response = await apiClient.get('/catalog/products/$slug');
    return ProductModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<Set<int>> getWishlistIds() async {
    final response = await apiClient.get('/wishlist');
    final data = response['data'] as Map<String, dynamic>;
    final ids = (data['product_ids'] as List<dynamic>? ?? []).cast<int>();
    return ids.toSet();
  }

  Future<({bool wishlisted, Set<int> productIds})> toggleWishlist(int productId) async {
    final response = await apiClient.post('/wishlist/toggle', body: {'product_id': productId});
    final data = response['data'] as Map<String, dynamic>;
    final ids = (data['product_ids'] as List<dynamic>? ?? []).cast<int>().toSet();
    return (wishlisted: data['wishlisted'] as bool? ?? false, productIds: ids);
  }

  Future<ProductReviewsSummary> getReviews(String slug) async {
    final response = await apiClient.get('/catalog/products/$slug/reviews');
    final data = (response['data'] as Map<String, dynamic>?) ?? {};
    final list = (data['reviews'] as List<dynamic>?) ?? [];
    return ProductReviewsSummary(
      averageRating: (data['average_rating'] as num?)?.toDouble() ?? 0,
      totalReviews: int.tryParse(data['total_reviews']?.toString() ?? '0') ?? 0,
      reviews: list
          .whereType<Map<String, dynamic>>()
          .map(ProductReviewModel.fromJson)
          .toList(),
    );
  }

  Future<ProductReviewModel> submitReview(
    int productId, {
    required int rating,
    String? comment,
  }) async {
    final response = await apiClient.post('/products/$productId/reviews', body: {
      'rating': rating,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    });
    return ProductReviewModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}

class ProductReviewModel {
  final int id;
  final String reviewerName;
  final int rating;
  final String? comment;
  final bool isVerifiedPurchase;
  final String? createdAt;

  const ProductReviewModel({
    required this.id,
    required this.reviewerName,
    required this.rating,
    this.comment,
    required this.isVerifiedPurchase,
    this.createdAt,
  });

  factory ProductReviewModel.fromJson(Map<String, dynamic> json) {
    return ProductReviewModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      reviewerName: json['reviewer_name']?.toString() ?? 'Kolektor',
      rating: int.tryParse(json['rating']?.toString() ?? '5') ?? 5,
      comment: json['comment']?.toString(),
      isVerifiedPurchase:
          json['is_verified_purchase'] == true || json['is_verified_purchase'] == 1,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class ProductReviewsSummary {
  final double averageRating;
  final int totalReviews;
  final List<ProductReviewModel> reviews;

  const ProductReviewsSummary({
    required this.averageRating,
    required this.totalReviews,
    required this.reviews,
  });
}
