class CartLineItem {
  final int id;
  final String itemType; // 'product' or 'package'
  final int refId;
  final String? slug;
  final String name;
  final String sku;
  final String? imageUrl;
  final double unitPrice;
  final int quantity;
  final double subtotal;
  final int availableStock;
  final String? availabilityStatus;

  const CartLineItem({
    required this.id,
    required this.itemType,
    required this.refId,
    this.slug,
    required this.name,
    required this.sku,
    this.imageUrl,
    required this.unitPrice,
    required this.quantity,
    required this.subtotal,
    required this.availableStock,
    this.availabilityStatus,
  });

  factory CartLineItem.fromJson(Map<String, dynamic> json) {
    return CartLineItem(
      id: json['id'] as int,
      itemType: json['item_type'] as String? ?? 'product',
      refId: json['ref_id'] as int? ?? 0,
      slug: json['slug'] as String?,
      name: json['name'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      unitPrice: (json['unit_price'] as num).toDouble(),
      quantity: json['quantity'] as int? ?? 1,
      subtotal: (json['subtotal'] as num).toDouble(),
      availableStock: json['available_stock'] as int? ?? 0,
      availabilityStatus: json['availability_status'] as String?,
    );
  }

  bool get isPackage => itemType == 'package';
}

class CartModel {
  final int cartId;
  final String status;
  final List<CartLineItem> items;
  final int itemCount;
  final double subtotal;
  final double total;

  const CartModel({
    required this.cartId,
    required this.status,
    required this.items,
    required this.itemCount,
    required this.subtotal,
    required this.total,
  });

  factory CartModel.fromJson(Map<String, dynamic> json) {
    return CartModel(
      cartId: json['cart_id'] as int? ?? 0,
      status: json['status'] as String? ?? 'active',
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => CartLineItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      itemCount: json['item_count'] as int? ?? 0,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
    );
  }
}
