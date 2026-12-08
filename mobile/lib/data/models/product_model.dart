class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? imageUrl;
  final int? productsCount;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.imageUrl,
    this.productsCount,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as int,
      name: json['name'] as String,
      slug: json['slug'] as String,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      productsCount: json['products_count'] as int?,
    );
  }
}

class ProductImageModel {
  final int id;
  final String imageUrl;
  final bool isPrimary;

  const ProductImageModel({
    required this.id,
    required this.imageUrl,
    required this.isPrimary,
  });

  factory ProductImageModel.fromJson(Map<String, dynamic> json) {
    return ProductImageModel(
      id: json['id'] as int,
      imageUrl: json['image_url'] as String,
      isPrimary: json['is_primary'] as bool? ?? false,
    );
  }
}

class ProductModel {
  final int id;
  final int? categoryId;
  final String? subCategory;
  final String name;
  final String slug;
  final String sku;
  final String? series;
  final String? manufacturer;
  final String? scale;
  final String productType;
  final List<String> tags;
  final String? description;
  final double price;
  final double? compareAtPrice;
  final int? discountPercent;
  final int stock;
  final int salesCount;
  final int lowStockThreshold;
  final bool isFeatured;
  final bool isActive;
  final bool isLowStock;
  final String? primaryImageUrl;
  final List<ProductImageModel> images;
  final CategoryModel? category;
  final double? relevanceScore;
  final String? matchReason;
  final String? blendBucket;

  const ProductModel({
    required this.id,
    this.categoryId,
    this.subCategory,
    required this.name,
    required this.slug,
    required this.sku,
    this.series,
    this.manufacturer,
    this.scale,
    this.productType = 'anime_figure',
    this.tags = const [],
    this.description,
    required this.price,
    this.compareAtPrice,
    this.discountPercent,
    required this.stock,
    this.salesCount = 0,
    this.lowStockThreshold = 5,
    required this.isFeatured,
    this.isActive = true,
    required this.isLowStock,
    this.primaryImageUrl,
    required this.images,
    this.category,
    this.relevanceScore,
    this.matchReason,
    this.blendBucket,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final parsedTags = rawTags is List
        ? rawTags.map((e) => e.toString()).toList()
        : const <String>[];

    return ProductModel(
      id: json['id'] as int,
      categoryId: json['category_id'] as int?,
      subCategory: json['sub_category'] as String?,
      name: (json['name'] ?? json['title']) as String,
      slug: json['slug'] as String,
      sku: json['sku'] as String? ?? '',
      series: json['series'] as String?,
      manufacturer: json['manufacturer'] as String?,
      scale: json['scale'] as String?,
      productType: json['product_type'] as String? ?? 'anime_figure',
      tags: parsedTags,
      description: json['description'] as String?,
      price: (json['price'] as num).toDouble(),
      compareAtPrice: (json['compare_at_price'] as num?)?.toDouble(),
      discountPercent: json['discount_percent'] as int?,
      stock: json['stock'] as int? ?? 0,
      salesCount: json['sales_count'] as int? ?? 0,
      lowStockThreshold: json['low_stock_threshold'] as int? ?? 5,
      isFeatured: json['is_featured'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      isLowStock: json['is_low_stock'] as bool? ?? false,
      primaryImageUrl: json['primary_image_url'] as String?,
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => ProductImageModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      category: json['category'] != null
          ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      relevanceScore: (json['relevance_score'] as num?)?.toDouble(),
      matchReason: json['match_reason'] as String?,
      blendBucket: json['blend_bucket'] as String?,
    );
  }

  bool get hasDiscount => compareAtPrice != null && compareAtPrice! > price;
}

class ProductListResult {
  final List<ProductModel> products;
  final int currentPage;
  final int lastPage;
  final int total;

  const ProductListResult({
    required this.products,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  bool get hasNextPage => currentPage < lastPage;
}
