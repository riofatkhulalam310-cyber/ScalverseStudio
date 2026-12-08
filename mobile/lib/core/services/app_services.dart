import 'package:flutter/foundation.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/admin_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/cart_repository.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/package_repository.dart';
import '../../data/repositories/product_repository.dart';
import '../../data/repositories/rental_repository.dart';
import '../network/api_client.dart';

class AppServices {
  final ApiClient apiClient;
  late final AuthRepository authRepository;
  late final ProductRepository productRepository;
  late final CartRepository cartRepository;
  late final OrderRepository orderRepository;
  late final PackageRepository packageRepository;
  late final RentalRepository rentalRepository;
  late final AdminRepository adminRepository;
  late final NotificationRepository notificationRepository;

  final ValueNotifier<UserModel?> currentUser = ValueNotifier<UserModel?>(null);
  final ValueNotifier<int> cartCount = ValueNotifier<int>(0);
  final ValueNotifier<Set<int>> wishlistIds = ValueNotifier<Set<int>>(<int>{});
  final ValueNotifier<int> unreadNotifications = ValueNotifier<int>(0);

  AppServices({ApiClient? client}) : apiClient = client ?? ApiClient() {
    authRepository = AuthRepository(apiClient: apiClient);
    productRepository = ProductRepository(apiClient: apiClient);
    cartRepository = CartRepository(apiClient: apiClient);
    orderRepository = OrderRepository(apiClient: apiClient);
    packageRepository = PackageRepository(apiClient: apiClient);
    rentalRepository = RentalRepository(apiClient: apiClient);
    adminRepository = AdminRepository(apiClient: apiClient);
    notificationRepository = NotificationRepository(apiClient);
  }

  bool get isLoggedIn => currentUser.value != null;
  bool get isAdmin => currentUser.value?.isAdmin ?? false;

  Future<void> syncSession(UserModel? user) async {
    currentUser.value = user;
    if (user == null) {
      cartCount.value = 0;
      wishlistIds.value = <int>{};
      unreadNotifications.value = 0;
      return;
    }
    await Future.wait([
      refreshCartCount(),
      refreshWishlist(),
      refreshNotifications(),
    ]);
  }

  Future<void> refreshCartCount() async {
    if (!isLoggedIn) {
      cartCount.value = 0;
      return;
    }
    try {
      final cart = await cartRepository.getCart();
      cartCount.value = cart.itemCount;
    } catch (_) {}
  }

  Future<void> refreshWishlist() async {
    if (!isLoggedIn) {
      wishlistIds.value = <int>{};
      return;
    }
    try {
      wishlistIds.value = await productRepository.getWishlistIds();
    } catch (_) {}
  }

  Future<void> refreshNotifications() async {
    if (!isLoggedIn) {
      unreadNotifications.value = 0;
      return;
    }
    try {
      final feed = await notificationRepository.fetchNotifications();
      unreadNotifications.value = feed.unreadCount;
    } catch (_) {}
  }

  Future<void> logout() async {
    await authRepository.logout();
    await syncSession(null);
  }
}
