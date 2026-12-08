import '../../core/network/api_client.dart';
import '../models/rental_model.dart';

class RentalRepository {
  final ApiClient apiClient;

  RentalRepository({required this.apiClient});

  Future<List<RentalItemModel>> getRentals({
    String? search,
    String sort = 'newest',
  }) async {
    final params = <String, String>{
      'per_page': '30',
      'sort': sort,
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final response = await apiClient.get('/rentals?$query');
    final data = response['data'] as List<dynamic>;
    return data
        .map((e) => RentalItemModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RentalItemModel> getRental(String slug) async {
    final response = await apiClient.get('/rentals/$slug');
    return RentalItemModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<RentalAvailabilityResult> checkAvailability({
    required String slug,
    required String startDate,
    required String endDate,
    int quantity = 1,
  }) async {
    final response = await apiClient.get(
      '/rentals/$slug/availability?start_date=$startDate&end_date=$endDate&quantity=$quantity',
    );
    return RentalAvailabilityResult.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  Future<RentalBookingModel> createBooking({
    required int rentalItemId,
    required int quantity,
    required String startDate,
    required String endDate,
    required String customerName,
    required String customerPhone,
    required String shippingAddress,
    String? notes,
  }) async {
    final response = await apiClient.post('/rental-bookings', body: {
      'rental_item_id': rentalItemId,
      'quantity': quantity,
      'start_date': startDate,
      'end_date': endDate,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'shipping_address': shippingAddress,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    });
    return RentalBookingModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  Future<List<RentalBookingModel>> getMyBookings() async {
    final response = await apiClient.get('/rental-bookings?per_page=30');
    final data = response['data'] as List<dynamic>;
    return data
        .map((e) => RentalBookingModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<RentalBookingModel> cancelBooking(int bookingId) async {
    final response = await apiClient.patch('/rental-bookings/$bookingId/cancel');
    return RentalBookingModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  Future<RentalBookingModel> confirmRentalPayment(
    int bookingId, {
    String? reference,
    String? proofImage,
  }) async {
    final response = await apiClient.post('/rental-bookings/$bookingId/confirm-payment', body: {
      if (reference != null && reference.isNotEmpty) 'payment_reference': reference,
      if (proofImage != null && proofImage.isNotEmpty) 'payment_proof_image': proofImage,
    });
    return RentalBookingModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }
}
