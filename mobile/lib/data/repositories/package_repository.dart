import '../../core/network/api_client.dart';
import '../models/package_model.dart';

class PackageRepository {
  final ApiClient apiClient;

  PackageRepository({required this.apiClient});

  Future<List<PackageModel>> getPackages({
    String? search,
    String? packageType,
    String? availabilityStatus,
    String sort = 'newest',
  }) async {
    final params = <String, String>{
      'per_page': '30',
      'sort': sort,
      if (search != null && search.isNotEmpty) 'search': search,
      if (packageType != null && packageType.isNotEmpty) 'package_type': packageType,
      if (availabilityStatus != null && availabilityStatus.isNotEmpty)
        'availability_status': availabilityStatus,
    };
    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    final response = await apiClient.get('/packages?$query');
    final data = response['data'] as List<dynamic>;
    return data
        .map((e) => PackageModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<PackageModel> getPackage(String slug) async {
    final response = await apiClient.get('/packages/$slug');
    return PackageModel.fromJson(response['data'] as Map<String, dynamic>);
  }
}
