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
  final String? shippingCourier;
  final String? shippingService;
  final String? trackingNumber;
  final String? shippedAt;
  final String? couponCode;
  final double discountAmount;
  final String paymentMethod;
  final String paymentStatus;
  final String? paymentReference;
  final String? paymentProofImage;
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
    this.shippingCourier,
    this.shippingService,
    this.trackingNumber,
    this.shippedAt,
    this.couponCode,
    this.discountAmount = 0,
    required this.paymentMethod,
    required this.paymentStatus,
    this.paymentReference,
    this.paymentProofImage,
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
      shippingCourier: json['shipping_courier'] as String?,
      shippingService: json['shipping_service'] as String?,
      trackingNumber: json['tracking_number'] as String?,
      shippedAt: json['shipped_at'] as String?,
      couponCode: json['coupon_code'] as String?,
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: json['payment_method'] as String? ?? 'bank_transfer',
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      paymentReference: json['payment_reference'] as String?,
      paymentProofImage: json['payment_proof_image'] as String?,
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

class ShippingRateOption {
  final String courier;
  final String service;
  final String label;
  final String estimatedDays;
  final double cost;

  const ShippingRateOption({
    required this.courier,
    required this.service,
    required this.label,
    required this.estimatedDays,
    required this.cost,
  });

  factory ShippingRateOption.fromJson(Map<String, dynamic> json) {
    return ShippingRateOption(
      courier: json['courier']?.toString() ?? '',
      service: json['service']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      estimatedDays: json['estimated_days']?.toString() ?? '',
      cost: (json['cost'] as num?)?.toDouble() ?? 0,
    );
  }
}

class CouponPreview {
  final String code;
  final String title;
  final String discountType;
  final double discountValue;
  final double minOrderAmount;
  final double? maxDiscountAmount;
  final double discountAmount;

  const CouponPreview({
    required this.code,
    required this.title,
    required this.discountType,
    required this.discountValue,
    this.minOrderAmount = 0,
    this.maxDiscountAmount,
    this.discountAmount = 0,
  });

  factory CouponPreview.fromJson(Map<String, dynamic> json) {
    return CouponPreview(
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      discountType: json['discount_type']?.toString() ?? 'fixed',
      discountValue: (json['discount_value'] as num?)?.toDouble() ?? 0,
      minOrderAmount: (json['min_order_amount'] as num?)?.toDouble() ?? 0,
      maxDiscountAmount: (json['max_discount_amount'] as num?)?.toDouble(),
      discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0,
    );
  }
}
