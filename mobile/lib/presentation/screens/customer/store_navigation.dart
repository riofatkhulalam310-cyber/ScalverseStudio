import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/product_model.dart';
import '../admin/admin_dashboard_screen.dart';
import '../auth/login_screen.dart';
import '../catalog/catalog_screen.dart';
import '../catalog/product_detail_screen.dart';
import '../package/package_catalog_screen.dart';
import '../package/package_detail_screen.dart';
import '../rental/my_rentals_screen.dart';
import '../rental/rental_catalog_screen.dart';
import '../rental/rental_detail_screen.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'order_history_screen.dart';

class StoreNavigator {
  static void goHome(BuildContext context, AppServices services) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => HomeScreen(services: services)),
      (route) => false,
    );
  }

  static void openShop(
    BuildContext context,
    AppServices services, {
    String? search,
    String? categorySlug,
  }) {
    String? resolvedSearch = search;
    String? resolvedCat = categorySlug;
    if (search != null && search.startsWith('__cat__:')) {
      resolvedCat = search.substring('__cat__:'.length);
      resolvedSearch = null;
    }
    if (resolvedSearch != null && resolvedSearch.trim().isNotEmpty) {
      services.recommendationRepository
          .trackInteraction(eventType: 'search', searchQuery: resolvedSearch.trim())
          .then((_) => services.notifyFypUpdated());
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CatalogScreen(
          services: services,
          initialSearch: resolvedSearch,
          initialCategorySlug: resolvedCat,
        ),
      ),
    );
  }

  static void openProduct(BuildContext context, AppServices services, String slug) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(services: services, slug: slug),
      ),
    );
  }

  static void openPackages(BuildContext context, AppServices services) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PackageCatalogScreen(services: services)),
    );
  }

  static void openPackageDetail(BuildContext context, AppServices services, String slug) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PackageDetailScreen(services: services, slug: slug),
      ),
    );
  }

  static void openRentals(BuildContext context, AppServices services) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => RentalCatalogScreen(services: services)),
    );
  }

  static void openRentalDetail(BuildContext context, AppServices services, String slug) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RentalDetailScreen(services: services, slug: slug),
      ),
    );
  }

  static Future<bool> ensureAuthenticated(BuildContext context, AppServices services) async {
    if (services.isLoggedIn) return true;
    final loggedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LoginScreen(services: services, popOnSuccess: true),
      ),
    );
    return loggedIn == true && services.isLoggedIn;
  }

  static Future<void> openCart(BuildContext context, AppServices services) async {
    if (!await ensureAuthenticated(context, services)) return;
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CartScreen(services: services)),
    );
  }

  static Future<void> openOrders(BuildContext context, AppServices services) async {
    if (!await ensureAuthenticated(context, services)) return;
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OrderHistoryScreen(services: services)),
    );
  }

  static Future<void> openNotifications(BuildContext context, AppServices services) async {
    if (!await ensureAuthenticated(context, services)) return;
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(
          services: services,
          onNavigateOrders: () => openOrders(context, services),
          onNavigateRentals: () => openMyRentals(context, services),
        ),
      ),
    );
  }

  static Future<void> openMyRentals(BuildContext context, AppServices services) async {
    if (!await ensureAuthenticated(context, services)) return;
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MyRentalsScreen(services: services)),
    );
  }

  static void openAuth(BuildContext context, AppServices services) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LoginScreen(services: services, popOnSuccess: true)),
    );
  }

  static void openAdmin(BuildContext context, AppServices services) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdminDashboardScreen(
          repository: services.adminRepository,
          services: services,
        ),
      ),
    );
  }

  static Future<void> quickAddProduct(
    BuildContext context,
    AppServices services,
    ProductModel product,
  ) async {
    if (!await ensureAuthenticated(context, services)) return;
    try {
      final cart = await services.cartRepository.addProduct(
        productId: product.id,
        quantity: 1,
      );
      services.cartCount.value = cart.itemCount;
      services.notifyFypUpdated();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text('${product.name} added to cart.'),
          action: SnackBarAction(
            label: 'VIEW CART',
            textColor: AppColors.primaryAccent,
            onPressed: () => openCart(context, services),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.surfaceElevated, content: Text(e.firstError)),
      );
    }
  }

  static Future<void> toggleWishlist(
    BuildContext context,
    AppServices services,
    int productId,
  ) async {
    if (!await ensureAuthenticated(context, services)) return;
    try {
      final res = await services.productRepository.toggleWishlist(productId);
      services.wishlistIds.value = res.productIds;
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    }
  }
}
