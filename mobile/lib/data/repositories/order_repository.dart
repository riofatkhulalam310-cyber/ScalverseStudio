import '../../core/network/api_client.dart';
import '../models/order_model.dart';

class OrderRepository {
  final ApiClient apiClient;

  OrderRepository({required this.apiClient});

  Future<List<ShippingRateOption>> getShippingRates({String? province}) async {
    final q = (province != null && province.trim().isNotEmpty)
        ? '?province=${Uri.encodeQueryComponent(province.trim())}'
        : '';
    final response = await apiClient.get('/shipping/rates$q');
    final data = response['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ShippingRateOption.fromJson)
        .toList();
  }

  Future<List<CouponPreview>> getCoupons() async {
    final response = await apiClient.get('/coupons');
    final data = response['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(CouponPreview.fromJson)
        .toList();
  }

  Future<CouponPreview> validateCoupon({
    required String code,
    required double subtotal,
  }) async {
    final response = await apiClient.post('/coupons/validate', body: {
      'code': code.trim(),
      'subtotal': subtotal,
    });
    return CouponPreview.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> checkout({
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String shippingAddress,
    required String shippingCity,
    required String shippingProvince,
    required String shippingPostalCode,
    required String paymentMethod,
    String? shippingCourier,
    String? shippingService,
    String? couponCode,
    String? notes,
  }) async {
    final response = await apiClient.post('/checkout', body: {
      'customer_name': customerName,
      'customer_email': customerEmail,
      'customer_phone': customerPhone,
      'shipping_address': shippingAddress,
      'shipping_city': shippingCity,
      'shipping_province': shippingProvince,
      'shipping_postal_code': shippingPostalCode,
      'payment_method': paymentMethod,
      if (shippingCourier != null && shippingCourier.isNotEmpty)
        'shipping_courier': shippingCourier,
      if (shippingService != null && shippingService.isNotEmpty)
        'shipping_service': shippingService,
      if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    return OrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<List<OrderModel>> getOrders({int page = 1}) async {
    final response = await apiClient.get('/orders?page=$page&per_page=30');
    final data = response['data'] as List<dynamic>;
    return data
        .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<OrderModel> getOrder(int id) async {
    final response = await apiClient.get('/orders/$id');
    return OrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<OrderModel> confirmOrderPayment(
    int orderId, {
    String? reference,
    String? proofImage,
  }) async {
    final response = await apiClient.post('/orders/$orderId/confirm-payment', body: {
      if (reference != null && reference.isNotEmpty) 'payment_reference': reference,
      if (proofImage != null && proofImage.isNotEmpty) 'payment_proof_image': proofImage,
    });
    return OrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}
