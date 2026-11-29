import 'package:flutter/material.dart';
import '../../core/services/app_services.dart';
import '../../core/theme/app_theme.dart';
import '../screens/customer/store_navigation.dart';

class ScaleverseBottomNav extends StatelessWidget {
  final AppServices services;
  final int currentIndex;

  const ScaleverseBottomNav({
    super.key,
    required this.services,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.secondaryBackground,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: ValueListenableBuilder<int>(
          valueListenable: services.cartCount,
          builder: (context, count, _) => NavigationBar(
            height: 64,
            selectedIndex: currentIndex,
            onDestinationSelected: (index) {
              if (index == currentIndex) return;
              switch (index) {
                case 0:
                  StoreNavigator.goHome(context, services);
                  break;
                case 1:
                  StoreNavigator.openShop(context, services);
                  break;
                case 2:
                  StoreNavigator.openPackages(context, services);
                  break;
                case 3:
                  StoreNavigator.openRentals(context, services);
                  break;
                case 4:
                  StoreNavigator.openCart(context, services);
                  break;
              }
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home, color: AppColors.primaryAccent),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront, color: AppColors.primaryAccent),
                label: 'Shop',
              ),
              const NavigationDestination(
                icon: Icon(Icons.layers_outlined),
                selectedIcon: Icon(Icons.layers, color: AppColors.primaryAccent),
                label: 'Packages',
              ),
              const NavigationDestination(
                icon: Icon(Icons.event_available_outlined),
                selectedIcon: Icon(Icons.event_available, color: AppColors.primaryAccent),
                label: 'Rentals',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  backgroundColor: AppColors.primaryAccent,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  backgroundColor: AppColors.primaryAccent,
                  child: const Icon(Icons.shopping_cart, color: AppColors.primaryAccent),
                ),
                label: 'Cart',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
