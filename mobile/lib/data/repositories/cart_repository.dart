import '../../core/network/api_client.dart';
import '../models/cart_model.dart';

class CartRepository {
  final ApiClient apiClient;

  CartRepository({required this.apiClient});

  Future<CartModel> getCart() async {
    final response = await apiClient.get('/cart');
    return CartModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<CartModel> addProduct({required int productId, int quantity = 1}) async {
    final response = await apiClient.post('/cart/items', body: {
      'product_id': productId,
      'quantity': quantity,
    });
    return CartModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<CartModel> updateProductQuantity({
    required int cartItemId,
    required int quantity,
  }) async {
    final response = await apiClient.patch('/cart/items/$cartItemId', body: {
      'quantity': quantity,
    });
    return CartModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<CartModel> removeProduct(int cartItemId) async {
    final response = await apiClient.delete('/cart/items/$cartItemId');
    return CartModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<CartModel> addPackage({required int packageId, int quantity = 1}) async {
    final response = await apiClient.post('/cart/packages', body: {
      'package_id': packageId,
      'quantity': quantity,
    });
    return CartModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<CartModel> updatePackageQuantity({
    required int cartPackageItemId,
    required int quantity,
  }) async {
    final response = await apiClient.patch('/cart/packages/$cartPackageItemId', body: {
      'quantity': quantity,
    });
    return CartModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<CartModel> removePackage(int cartPackageItemId) async {
    final response = await apiClient.delete('/cart/packages/$cartPackageItemId');
    return CartModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}
