import '../../core/network/api_client.dart';

class AdminRepository {
  final ApiClient apiClient;
  AdminRepository({required this.apiClient});

  /// Extracts a list of maps whether the API returns `data: [...]` directly
  /// or a Laravel paginator envelope `data: { current_page: ..., data: [...] }`.
  static List<Map<String, dynamic>> extractItems(Map<String, dynamic> response) {
    final dynamic root = response['data'];
    final List<dynamic> list;
    if (root is List<dynamic>) {
      list = root;
    } else if (root is Map && root['data'] is List<dynamic>) {
      list = root['data'] as List<dynamic>;
    } else {
      return const [];
    }
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> dashboard() => apiClient.get('/admin/dashboard');

  // Categories (existing)
  Future<List<Map<String, dynamic>>> categories() async {
    final response = await apiClient.get('/admin/categories?per_page=100');
    return (response['data'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> createCategory({
    required String name,
    String? description,
  }) =>
      apiClient.post('/admin/categories', body: {
        'name': name,
        if (description?.isNotEmpty ?? false) 'description': description,
      });

  Future<Map<String, dynamic>> updateCategory(
    int id, {
    required String name,
    String? description,
  }) =>
      apiClient.put('/admin/categories/$id', body: {
        'name': name,
        'description': description,
      });

  Future<void> deleteCategory(int id) async {
    await apiClient.delete('/admin/categories/$id');
  }

  // Products CRUD
  Future<Map<String, dynamic>> products({String? search, bool lowStock = false, int page = 1}) =>
      _list('/admin/products', {
        'search': search,
        if (lowStock) 'low_stock': '1',
        'page': '$page',
        'per_page': '50',
      });

  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> payload) =>
      apiClient.post('/admin/products', body: payload);

  Future<Map<String, dynamic>> updateProduct(int id, Map<String, dynamic> payload) =>
      apiClient.put('/admin/products/$id', body: payload);

  Future<Map<String, dynamic>> updateProductStock(int id, int stock) =>
      apiClient.patch('/admin/products/$id/stock', body: {'stock': stock});

  Future<void> deleteProduct(int id) async {
    await apiClient.delete('/admin/products/$id');
  }

  // Packages CRUD
  Future<Map<String, dynamic>> packages({String? search, int page = 1}) =>
      _list('/admin/packages', {'search': search, 'page': '$page', 'per_page': '50'});

  Future<Map<String, dynamic>> createPackage(Map<String, dynamic> payload) =>
      apiClient.post('/admin/packages', body: payload);

  Future<Map<String, dynamic>> updatePackage(int id, Map<String, dynamic> payload) =>
      apiClient.put('/admin/packages/$id', body: payload);

  Future<void> deletePackage(int id) async {
    await apiClient.delete('/admin/packages/$id');
  }

  // Rentals & Bookings CRUD
  Future<Map<String, dynamic>> rentals({String? search, int page = 1}) =>
      _list('/admin/rentals', {'search': search, 'page': '$page', 'per_page': '50'});

  Future<Map<String, dynamic>> createRental(Map<String, dynamic> payload) =>
      apiClient.post('/admin/rentals', body: payload);

  Future<Map<String, dynamic>> updateRental(int id, Map<String, dynamic> payload) =>
      apiClient.put('/admin/rentals/$id', body: payload);

  Future<void> deleteRental(int id) async {
    await apiClient.delete('/admin/rentals/$id');
  }

  Future<Map<String, dynamic>> rentalBookings({
    String? search,
    String? status,
    String? paymentStatus,
    int page = 1,
  }) =>
      _list('/admin/rental-bookings', {
        'search': search,
        'status': status,
        'payment_status': paymentStatus,
        'page': '$page',
        'per_page': '50',
      });

  Future<Map<String, dynamic>> updateRentalBookingStatus(
    int id, {
    required String status,
    String? paymentStatus,
    String? adminNotes,
  }) =>
      apiClient.patch('/admin/rental-bookings/$id/status', body: {
        'status': status,
        'payment_status': ?paymentStatus,
        if (adminNotes != null && adminNotes.isNotEmpty) 'admin_notes': adminNotes,
      });

  // Carts, Orders, Activity
  Future<Map<String, dynamic>> carts({
    String? search,
    String? status,
    String? date,
    int page = 1,
  }) =>
      _list('/admin/carts', {
        'search': search,
        'status': status,
        'date': date,
        'page': '$page',
      });

  Future<Map<String, dynamic>> cart(int id) => apiClient.get('/admin/carts/$id');

  Future<Map<String, dynamic>> orders({
    String? search,
    String? status,
    String? paymentStatus,
    bool needsApproval = false,
    int page = 1,
    int perPage = 50,
  }) =>
      _list('/admin/orders', {
        'search': search,
        'status': status,
        'payment_status': paymentStatus,
        if (needsApproval) 'needs_approval': '1',
        'page': '$page',
        'per_page': '$perPage',
      });

  Future<Map<String, dynamic>> order(int id) => apiClient.get('/admin/orders/$id');

  Future<Map<String, dynamic>> updateOrderStatus(
    int id, {
    required String status,
    String? paymentStatus,
    String? trackingNumber,
    String? shippingCourier,
    String? shippingService,
  }) =>
      apiClient.patch('/admin/orders/$id/status', body: {
        'status': status,
        'payment_status': ?paymentStatus,
        if (trackingNumber != null && trackingNumber.isNotEmpty)
          'tracking_number': trackingNumber,
        if (shippingCourier != null && shippingCourier.isNotEmpty)
          'shipping_courier': shippingCourier,
        if (shippingService != null && shippingService.isNotEmpty)
          'shipping_service': shippingService,
      });

  Future<Map<String, dynamic>> activityLogs({int page = 1}) =>
      _list('/admin/activity-logs', {'page': '$page'});

  Future<Map<String, dynamic>> _list(String path, Map<String, String?> values) {
    final query = values.entries
        .where((entry) => entry.value != null && entry.value!.isNotEmpty)
        .map((entry) => '${entry.key}=${Uri.encodeQueryComponent(entry.value!)}')
        .join('&');
    return apiClient.get(query.isEmpty ? path : '$path?$query');
  }
}
