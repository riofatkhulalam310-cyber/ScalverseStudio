import '../../core/network/api_client.dart';
import '../models/order_model.dart';

class OrderRepository {
  final ApiClient apiClient;

  OrderRepository({required this.apiClient});

  Future<OrderModel> checkout({
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String shippingAddress,
    required String shippingCity,
    required String shippingProvince,
    required String shippingPostalCode,
    required String paymentMethod,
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

  Future<OrderModel> confirmOrderPayment(int orderId, {String? reference}) async {
    final response = await apiClient.post('/orders/$orderId/confirm-payment', body: {
      if (reference != null && reference.isNotEmpty) 'payment_reference': reference,
    });
    return OrderModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}
