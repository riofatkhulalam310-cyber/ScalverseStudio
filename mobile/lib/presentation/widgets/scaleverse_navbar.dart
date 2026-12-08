import 'package:flutter/material.dart';
import '../../core/services/app_services.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/product_model.dart';
import '../screens/auth/login_screen.dart';
import '../screens/customer/notifications_screen.dart';
import 'scaleverse_wordmark.dart';

enum NavSection { home, shop, categories, rentals, packages, about, contact }

class ScaleverseNavbar extends StatefulWidget implements PreferredSizeWidget {
  final AppServices services;
  final NavSection activeSection;
  final List<CategoryModel> categories;
  final VoidCallback onGoHome;
  final ValueChanged<String?> onOpenShop;
  final VoidCallback onOpenRentals;
  final VoidCallback onOpenPackages;
  final VoidCallback onOpenCart;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenMyRentals;
  final VoidCallback onOpenAuth;
  final VoidCallback onOpenAdmin;
  final VoidCallback? onAboutTap;
  final VoidCallback? onContactTap;

  const ScaleverseNavbar({
    super.key,
    required this.services,
    this.activeSection = NavSection.home,
    this.categories = const [],
    required this.onGoHome,
    required this.onOpenShop,
    required this.onOpenRentals,
    required this.onOpenPackages,
    required this.onOpenCart,
    required this.onOpenOrders,
    required this.onOpenMyRentals,
    required this.onOpenAuth,
    required this.onOpenAdmin,
    this.onAboutTap,
    this.onContactTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  State<ScaleverseNavbar> createState() => _ScaleverseNavbarState();
}

class _ScaleverseNavbarState extends State<ScaleverseNavbar> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _submitSearch() {
    widget.onOpenShop(_searchCtrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1040;
    final showSecondaryLinks = width >= 1180;
    final isCompactPhone = width < 430;

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0A0B0E),
        border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 28 : 8),
            child: Row(
              children: [
                if (!isDesktop)
                  Builder(
                    builder: (ctx) => IconButton(
                      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.menu, color: AppColors.textPrimary),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                      tooltip: 'Menu',
                    ),
                  ),
                Flexible(
                  flex: isDesktop ? 0 : 1,
                  fit: isDesktop ? FlexFit.loose : FlexFit.tight,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: widget.onGoHome,
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: ScaleverseWordmark(compact: !isDesktop),
                        ),
                      ),
                    ),
                  ),
                ),
                if (isDesktop) ...[
                  const SizedBox(width: 24),
                  _NavLink(
                    label: 'Home',
                    active: widget.activeSection == NavSection.home,
                    onTap: widget.onGoHome,
                  ),
                  _NavLink(
                    label: 'Shop',
                    active: widget.activeSection == NavSection.shop,
                    onTap: () => widget.onOpenShop(null),
                  ),
                  _CategoriesDropdown(
                    categories: widget.categories,
                    active: widget.activeSection == NavSection.categories,
                    onSelected: (_) => widget.onOpenShop(null),
                    onPickCategory: (slug) => widget.onOpenShop('__cat__:$slug'),
                  ),
                  _NavLink(
                    label: 'Rentals',
                    active: widget.activeSection == NavSection.rentals,
                    onTap: widget.onOpenRentals,
                  ),
                  _NavLink(
                    label: 'Packages',
                    active: widget.activeSection == NavSection.packages,
                    onTap: widget.onOpenPackages,
                  ),
                  if (showSecondaryLinks && widget.onAboutTap != null)
                    _NavLink(
                      label: 'About',
                      active: widget.activeSection == NavSection.about,
                      onTap: widget.onAboutTap!,
                    ),
                  if (showSecondaryLinks && widget.onContactTap != null)
                    _NavLink(
                      label: 'Contact',
                      active: widget.activeSection == NavSection.contact,
                      onTap: widget.onContactTap!,
                    ),
                  const Spacer(),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: SizedBox(
                        height: 38,
                        child: TextField(
                          controller: _searchCtrl,
                          onSubmitted: (_) => _submitSearch(),
                          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Search products...',
                            prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textSecondary),
                            contentPadding: const EdgeInsets.symmetric(vertical: 8),
                            filled: true,
                            fillColor: AppColors.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(color: AppColors.borderSubtle),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(6),
                              borderSide: const BorderSide(color: AppColors.borderSubtle),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ] else
                  const SizedBox(width: 4),
                if (!isDesktop)
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.search, color: AppColors.textPrimary),
                    onPressed: () => widget.onOpenShop(null),
                    tooltip: 'Search catalog',
                  ),
                ValueListenableBuilder<int>(
                  valueListenable: widget.services.cartCount,
                  builder: (context, count, _) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        constraints: BoxConstraints(
                          minWidth: isCompactPhone ? 40 : 48,
                          minHeight: 40,
                        ),
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.shopping_cart_outlined, color: AppColors.textPrimary),
                        onPressed: widget.onOpenCart,
                        tooltip: 'Shopping Cart',
                      ),
                      if (count > 0)
                        Positioned(
                          right: 5,
                          top: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              count > 99 ? '99+' : '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (!isCompactPhone)
                  ValueListenableBuilder<int>(
                    valueListenable: widget.services.unreadNotifications,
                    builder: (context, unread, _) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.notifications_none_outlined, color: AppColors.textPrimary),
                          onPressed: _openNotifications,
                          tooltip: 'Notifikasi',
                        ),
                        if (unread > 0)
                          Positioned(
                            right: 6,
                            top: 5,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: AppColors.primaryAccent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                unread > 99 ? '99+' : '$unread',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ValueListenableBuilder(
                  valueListenable: widget.services.currentUser,
                  builder: (context, user, _) {
                    return PopupMenuButton<String>(
                      color: AppColors.surfaceElevated,
                      offset: const Offset(0, 44),
                      onSelected: (value) async {
                        switch (value) {
                          case 'notifications':
                            _openNotifications();
                            break;
                          case 'orders':
                            widget.onOpenOrders();
                            break;
                          case 'rentals':
                            widget.onOpenMyRentals();
                            break;
                          case 'admin':
                            widget.onOpenAdmin();
                            break;
                          case 'login':
                            widget.onOpenAuth();
                            break;
                          case 'logout':
                            await widget.services.logout();
                            break;
                        }
                      },
                      itemBuilder: (context) => [
                        if (user != null) ...[
                          PopupMenuItem<String>(
                            enabled: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  user.email,
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuDivider(),
                          const PopupMenuItem(value: 'notifications', child: Text('Notifikasi')),
                          const PopupMenuItem(value: 'orders', child: Text('Order History')),
                          const PopupMenuItem(value: 'rentals', child: Text('My Rental Bookings')),
                          if (user.isAdmin)
                            const PopupMenuItem(
                              value: 'admin',
                              child: Text('Admin Workspace', style: TextStyle(color: AppColors.primaryAccent)),
                            ),
                          const PopupMenuDivider(),
                          const PopupMenuItem(
                            value: 'logout',
                            child: Text('Sign Out', style: TextStyle(color: AppColors.primaryAccent)),
                          ),
                        ] else
                          const PopupMenuItem(
                            value: 'login',
                            child: Text('Sign In / Register'),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: AppColors.surfaceElevated,
                              child: Text(
                                user != null && user.name.isNotEmpty
                                    ? user.name[0].toUpperCase()
                                    : 'S',
                                style: TextStyle(
                                  color: user != null ? AppColors.primaryAccent : AppColors.textSecondary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (!isCompactPhone)
                              const Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.textSecondary),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openNotifications() async {
    if (!widget.services.isLoggedIn) {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => LoginScreen(services: widget.services, popOnSuccess: true),
        ),
      );
      if (!mounted || !widget.services.isLoggedIn) return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(
          services: widget.services,
          onNavigateOrders: widget.onOpenOrders,
          onNavigateRentals: widget.onOpenMyRentals,
        ),
      ),
    );
    widget.services.refreshNotifications();
  }
}

class _NavLink extends StatefulWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavLink({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final highlight = widget.active || _hovered;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: widget.active ? AppColors.primaryAccent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: highlight ? AppColors.textPrimary : AppColors.textSecondary,
              fontSize: 13,
              fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoriesDropdown extends StatelessWidget {
  final List<CategoryModel> categories;
  final bool active;
  final ValueChanged<String?> onSelected;
  final ValueChanged<String> onPickCategory;

  const _CategoriesDropdown({
    required this.categories,
    required this.active,
    required this.onSelected,
    required this.onPickCategory,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      color: AppColors.surfaceElevated,
      offset: const Offset(0, 36),
      onSelected: (slug) {
        if (slug == '__all__') {
          onSelected(null);
        } else {
          onPickCategory(slug);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: '__all__', child: Text('All Categories')),
        ...categories.map(
          (cat) => PopupMenuItem(
            value: cat.slug,
            child: Text(cat.name),
          ),
        ),
      ],
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Categories',
              style: TextStyle(
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 13,
                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
