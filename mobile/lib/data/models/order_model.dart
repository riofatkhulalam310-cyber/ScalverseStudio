class OrderLineModel {
  final int id;
  final String itemType;
  final String productName;
  final String? productSku;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const OrderLineModel({
    required this.id,
    required this.itemType,
    required this.productName,
    this.productSku,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  factory OrderLineModel.fromJson(Map<String, dynamic> json) {
    return OrderLineModel(
      id: json['id'] as int,
      itemType: json['item_type'] as String? ?? 'product',
      productName: json['product_name'] as String? ?? '',
      productSku: json['product_sku'] as String?,
      quantity: json['quantity'] as int? ?? 1,
      unitPrice: (json['unit_price'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
    );
  }
}

class OrderModel {
  final int id;
  final String orderNumber;
  final String? customerName;
  final String? customerEmail;
  final String? customerPhone;
  final String? shippingAddress;
  final String? shippingCity;
  final String? shippingProvince;
  final String? shippingPostalCode;
  final String paymentMethod;
  final String paymentStatus;
  final String? paymentReference;
  final String? paymentConfirmedAt;
  final String status;
  final double subtotal;
  final double shippingCost;
  final double totalAmount;
  final String? notes;
  final int itemCount;
  final List<OrderLineModel> items;
  final String? createdAt;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    this.customerName,
    this.customerEmail,
    this.customerPhone,
    this.shippingAddress,
    this.shippingCity,
    this.shippingProvince,
    this.shippingPostalCode,
    required this.paymentMethod,
    required this.paymentStatus,
    this.paymentReference,
    this.paymentConfirmedAt,
    required this.status,
    required this.subtotal,
    required this.shippingCost,
    required this.totalAmount,
    this.notes,
    required this.itemCount,
    required this.items,
    this.createdAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>?)
            ?.map((e) => OrderLineModel.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return OrderModel(
      id: json['id'] as int,
      orderNumber: json['order_number'] as String? ?? '',
      customerName: json['customer_name'] as String?,
      customerEmail: json['customer_email'] as String?,
      customerPhone: json['customer_phone'] as String?,
      shippingAddress: json['shipping_address'] as String?,
      shippingCity: json['shipping_city'] as String?,
      shippingProvince: json['shipping_province'] as String?,
      shippingPostalCode: json['shipping_postal_code'] as String?,
      paymentMethod: json['payment_method'] as String? ?? 'bank_transfer',
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      paymentReference: json['payment_reference'] as String?,
      paymentConfirmedAt: json['payment_confirmed_at'] as String?,
      status: json['status'] as String? ?? 'pending',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      shippingCost: (json['shipping_cost'] as num?)?.toDouble() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      notes: json['notes'] as String?,
      itemCount: json['item_count'] as int? ?? items.fold(0, (s, i) => s + i.quantity),
      items: items,
      createdAt: json['created_at'] as String?,
    );
  }
}
