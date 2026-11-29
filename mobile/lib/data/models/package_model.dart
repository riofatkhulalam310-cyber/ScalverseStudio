import 'product_model.dart';

class PackageComponentModel {
  final int id;
  final int? productId;
  final String componentName;
  final String componentType;
  final int quantity;

  const PackageComponentModel({
    required this.id,
    this.productId,
    required this.componentName,
    required this.componentType,
    required this.quantity,
  });

  factory PackageComponentModel.fromJson(Map<String, dynamic> json) {
    return PackageComponentModel(
      id: json['id'] as int? ?? 0,
      productId: json['product_id'] as int?,
      componentName: json['component_name'] as String? ?? '',
      componentType: json['component_type'] as String? ?? 'figure',
      quantity: json['quantity'] as int? ?? 1,
    );
  }
}

class PackageModel {
  final int id;
  final int? categoryId;
  final String name;
  final String slug;
  final String sku;
  final String packageType;
  final String? description;
  final String? imageUrl;
  final double price;
  final double? compareAtPrice;
  final int? discountPercent;
  final int stock;
  final String availabilityStatus;
  final String? preorderEstimate;
  final bool isFeatured;
  final bool isActive;
  final CategoryModel? category;
  final List<PackageComponentModel> components;

  const PackageModel({
    required this.id,
    this.categoryId,
    required this.name,
    required this.slug,
    required this.sku,
    required this.packageType,
    this.description,
    this.imageUrl,
    required this.price,
    this.compareAtPrice,
    this.discountPercent,
    required this.stock,
    required this.availabilityStatus,
    this.preorderEstimate,
    required this.isFeatured,
    required this.isActive,
    this.category,
    required this.components,
  });

  factory PackageModel.fromJson(Map<String, dynamic> json) {
    return PackageModel(
      id: json['id'] as int,
      categoryId: json['category_id'] as int?,
      name: json['name'] as String,
      slug: json['slug'] as String,
      sku: json['sku'] as String? ?? '',
      packageType: json['package_type'] as String? ?? 'character_diorama',
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      price: (json['price'] as num).toDouble(),
      compareAtPrice: (json['compare_at_price'] as num?)?.toDouble(),
      discountPercent: json['discount_percent'] as int?,
      stock: json['stock'] as int? ?? 0,
      availabilityStatus: json['availability_status'] as String? ?? 'ready_stock',
      preorderEstimate: json['preorder_estimate'] as String?,
      isFeatured: json['is_featured'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      category: json['category'] != null
          ? CategoryModel.fromJson(json['category'] as Map<String, dynamic>)
          : null,
      components: (json['components'] as List<dynamic>?)
              ?.map((e) => PackageComponentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  bool get isPreOrder => availabilityStatus == 'pre_order';
  bool get hasDiscount => compareAtPrice != null && compareAtPrice! > price;
}
