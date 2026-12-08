import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../widgets/payment_proof_viewer.dart';
import '../../widgets/scaleverse_wordmark.dart';
import '../auth/login_screen.dart';
import '../customer/home_screen.dart';
import '../customer/notifications_screen.dart';
import 'admin_order_management_screen.dart';
import 'admin_package_management_screen.dart';
import 'admin_product_management_screen.dart';
import 'admin_rental_management_screen.dart';
import 'category_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.repository,
    this.services,
    this.enableAutoRefresh = true,
  });

  final AdminRepository repository;
  final AppServices? services;
  final bool enableAutoRefresh;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _section = 0; // 0: Overview, 1: Active Carts, 2: Activity Log
  Map<String, dynamic>? _cachedData;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _errorMessage;
  int _pendingOrdersBadge = 0;
  int _pendingRentalsBadge = 0;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadSection();
    if (widget.enableAutoRefresh) {
      _autoRefreshTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted && _section == 0 && !_isMutating) {
          _loadSection(silent: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSection({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final Map<String, dynamic> res;
      switch (_section) {
        case 0:
          res = await widget.repository.dashboard();
          break;
        case 1:
          res = await widget.repository.carts();
          break;
        default:
          res = await widget.repository.activityLogs();
          break;
      }

      if (!mounted) return;
      final data = res['data'] is Map<String, dynamic>
          ? res['data'] as Map<String, dynamic>
          : <String, dynamic>{};

      if (_section == 0) {
        final stats = data['statistics'] as Map<String, dynamic>? ?? {};
        _pendingOrdersBadge = (stats['needs_approval_orders'] as num?)?.toInt() ??
            (stats['pending_orders'] as num?)?.toInt() ??
            0;
        _pendingRentalsBadge = (stats['needs_approval_rentals'] as num?)?.toInt() ??
            (stats['pending_rentals'] as num?)?.toInt() ??
            0;
      }

      setState(() {
        _cachedData = data;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _isLoading = false;
          _errorMessage = e is ApiException ? e.firstError : 'Could not load this workspace.';
        });
      }
    }
  }

  void _selectSection(int section, {bool initialNeedsApproval = false}) {
    Widget? pushed;
    switch (section) {
      case 3:
        pushed = AdminProductManagementScreen(repository: widget.repository);
        break;
      case 4:
        pushed = CategoryManagementScreen(repository: widget.repository);
        break;
      case 5:
        pushed = AdminPackageManagementScreen(repository: widget.repository);
        break;
      case 6:
        pushed = AdminRentalManagementScreen(repository: widget.repository);
        break;
      case 7:
        pushed = AdminOrderManagementScreen(
          repository: widget.repository,
          initialNeedsApproval: initialNeedsApproval,
        );
        break;
    }

    if (pushed != null) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => pushed!)).then((_) {
        if (mounted) _loadSection();
      });
      return;
    }

    setState(() => _section = section);
    _loadSection();
  }

  Future<void> _refresh() => _loadSection();

  Future<void> _handleOrderDecision(Map<String, dynamic> order, {required bool accept}) async {
    final orderNumber = order['order_number'] as String? ?? '#${order['id']}';
    final customerName = order['customer_name'] as String? ?? 'Customer';
    final total = formatRupiah(((order['total_amount'] as num?) ?? 0).toDouble());
    final method = ((order['payment_method'] as String?) ?? 'qris').toUpperCase();
    final ref = order['payment_reference'] as String?;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(accept ? 'Terima Pembayaran $orderNumber?' : 'Tolak Pesanan $orderNumber?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: $customerName'),
            Text('Total: $total • $method', style: const TextStyle(fontWeight: FontWeight.w700)),
            if (ref != null && ref.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Ref QRIS: $ref', style: const TextStyle(color: AppColors.warning)),
              ),
            const SizedBox(height: 10),
            Text(
              accept
                  ? 'Pastikan dana QRIS/transfer sudah masuk sebelum menerima. Pesanan akan masuk status PROCESSING (PAID).'
                  : 'Pesanan akan dibatalkan dan stok produk/paket akan dikembalikan otomatis.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: accept ? AppColors.success : Colors.redAccent,
              minimumSize: const Size(125, 40),
            ),
            child: Text(accept ? 'Terima Order' : 'Tolak Order'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _isMutating = true);
    try {
      await widget.repository.updateOrderStatus(
        order['id'] as int,
        status: accept ? 'processing' : 'cancelled',
        paymentStatus: accept ? 'paid' : 'failed',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text(
            accept
                ? 'Order $orderNumber diterima & pembayaran LUNAS.'
                : 'Order $orderNumber ditolak & stok dikembalikan.',
          ),
        ),
      );
      await _loadSection();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _handleRentalDecision(Map<String, dynamic> booking, {required bool accept}) async {
    final bookingNumber = booking['booking_number'] as String? ?? '#${booking['id']}';
    final customerName = booking['customer_name'] as String? ?? 'Customer';
    final total = formatRupiah(((booking['total_cost'] as num?) ?? 0).toDouble());
    final ref = booking['payment_reference'] as String?;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(accept ? 'Terima Rental $bookingNumber?' : 'Tolak Rental $bookingNumber?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: $customerName'),
            Text('Item: ${booking['rental_item_name'] ?? '-'}'),
            Text('Total: $total', style: const TextStyle(fontWeight: FontWeight.w700)),
            if (ref != null && ref.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Ref QRIS: $ref', style: const TextStyle(color: AppColors.warning)),
              ),
            const SizedBox(height: 10),
            Text(
              accept
                  ? 'Pembayaran rental akan ditandai LUNAS dan booking menjadi CONFIRMED.'
                  : 'Booking rental akan dibatalkan.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: accept ? AppColors.success : Colors.redAccent,
              minimumSize: const Size(125, 40),
            ),
            child: Text(accept ? 'Terima Rental' : 'Tolak Rental'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    setState(() => _isMutating = true);
    try {
      await widget.repository.updateRentalBookingStatus(
        booking['id'] as int,
        status: accept ? 'confirmed' : 'cancelled',
        paymentStatus: accept ? 'paid' : 'failed',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text(
            accept ? 'Rental $bookingNumber diterima & LUNAS.' : 'Rental $bookingNumber ditolak.',
          ),
        ),
      );
      await _loadSection();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _logout() async {
    final s = widget.services;
    if (s != null) {
      await s.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginScreen(services: s)),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 960;
    final isCompactPhone = width < 480;

    final Widget content;
    if (_isLoading && _cachedData == null) {
      content = const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent));
    } else if (_errorMessage != null && _cachedData == null) {
      content = _DashboardError(message: _errorMessage!, onRetry: _refresh);
    } else {
      final data = _cachedData ?? const <String, dynamic>{};
      final child = _section == 0
          ? _Overview(
              data: data,
              isMutating: _isMutating,
              onNavigate: _selectSection,
              onOrderDecision: _handleOrderDecision,
              onRentalDecision: _handleRentalDecision,
            )
          : _MonitoringList(data: data, section: _section);
      content = RefreshIndicator(onRefresh: _refresh, child: child);
    }

    return Scaffold(
      drawer: isDesktop
          ? null
          : Drawer(
              child: _AdminNavigation(
                selected: _section,
                pendingOrdersBadge: _pendingOrdersBadge,
                pendingRentalsBadge: _pendingRentalsBadge,
                onSelected: (i) {
                  Navigator.pop(context);
                  _selectSection(i);
                },
              ),
            ),
      appBar: AppBar(
        title: isDesktop ? const Text('Admin Operations') : const ScaleverseWordmark(compact: true),
        actions: [
          if (widget.services != null)
            isCompactPhone
                ? IconButton(
                    icon: const Icon(Icons.storefront_outlined, color: AppColors.textSecondary),
                    tooltip: 'Storefront',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => HomeScreen(services: widget.services!)),
                      );
                    },
                  )
                : TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => HomeScreen(services: widget.services!)),
                      );
                    },
                    icon: const Icon(Icons.storefront_outlined, size: 18, color: AppColors.textSecondary),
                    label: const Text('Storefront', style: TextStyle(color: AppColors.textSecondary)),
                  ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: 'Refresh',
          ),
          if (widget.services != null)
            ValueListenableBuilder<int>(
              valueListenable: widget.services!.unreadNotifications,
              builder: (context, unread, _) => Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_none_outlined),
                    tooltip: 'Notifikasi',
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => NotificationsScreen(
                            services: widget.services!,
                            onNavigateOrders: () => _selectSection(7),
                            onNavigateRentals: () => _selectSection(6),
                          ),
                        ),
                      );
                      widget.services!.refreshNotifications();
                    },
                  ),
                  if (unread > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          unread > 99 ? '99+' : '$unread',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (widget.services != null)
            IconButton(
              icon: const Icon(Icons.logout, color: AppColors.primaryAccent),
              onPressed: _logout,
              tooltip: 'Sign Out',
            ),
          const SizedBox(width: 4),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : SafeArea(
              top: false,
              child: NavigationBar(
                selectedIndex: 0,
                onDestinationSelected: (idx) {
                  switch (idx) {
                    case 0:
                      _selectSection(0);
                      break;
                    case 1:
                      _selectSection(7); // Orders
                      break;
                    case 2:
                      _selectSection(3); // Products
                      break;
                    case 3:
                      _selectSection(6); // Rentals
                      break;
                  }
                },
                destinations: [
                  const NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Overview'),
                  NavigationDestination(
                    icon: _NavBadgeIcon(icon: Icons.receipt_long_outlined, count: _pendingOrdersBadge),
                    label: 'Orders',
                  ),
                  const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), label: 'Products'),
                  NavigationDestination(
                    icon: _NavBadgeIcon(icon: Icons.event_available_outlined, count: _pendingRentalsBadge),
                    label: 'Rentals',
                  ),
                ],
              ),
            ),
      body: isDesktop
          ? Row(
              children: [
                SizedBox(
                  width: 248,
                  child: _AdminNavigation(
                    selected: _section,
                    pendingOrdersBadge: _pendingOrdersBadge,
                    pendingRentalsBadge: _pendingRentalsBadge,
                    onSelected: (i) => _selectSection(i),
                  ),
                ),
                const VerticalDivider(width: 1, color: AppColors.borderSubtle),
                Expanded(child: content),
              ],
            )
          : content,
    );
  }
}

class _NavBadgeIcon extends StatelessWidget {
  final IconData icon;
  final int count;

  const _NavBadgeIcon({required this.icon, required this.count});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return Icon(icon);
    return Badge(
      backgroundColor: AppColors.primaryAccent,
      label: Text(count > 99 ? '99+' : '$count', style: const TextStyle(fontSize: 10, color: Colors.white)),
      child: Icon(icon),
    );
  }
}

class _AdminNavigation extends StatelessWidget {
  const _AdminNavigation({
    required this.selected,
    required this.pendingOrdersBadge,
    required this.pendingRentalsBadge,
    required this.onSelected,
  });

  final int selected;
  final int pendingOrdersBadge;
  final int pendingRentalsBadge;
  final ValueChanged<int> onSelected;

  static const _items = [
    (0, 'Overview', Icons.dashboard_outlined),
    (7, 'Orders', Icons.receipt_long_outlined),
    (3, 'Products & Stock', Icons.inventory_2_outlined),
    (5, 'Packages & Dioramas', Icons.layers_outlined),
    (6, 'Rentals & Bookings', Icons.event_available_outlined),
    (4, 'Categories', Icons.category_outlined),
    (1, 'Active Carts', Icons.shopping_cart_outlined),
    (2, 'Activity Log', Icons.history_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.secondaryBackground,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: ScaleverseWordmark(),
            ),
            const SizedBox(height: 28),
            const Padding(
              padding: EdgeInsets.only(left: 12),
              child: Text(
                'ADMIN WORKSPACE',
                style: TextStyle(fontSize: 10, letterSpacing: 1.3, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView(
                children: _items.map((item) {
                  final badgeCount = item.$1 == 7
                      ? pendingOrdersBadge
                      : (item.$1 == 6 ? pendingRentalsBadge : 0);
                  return _NavigationTile(
                    label: item.$2,
                    icon: item.$3,
                    badgeCount: badgeCount,
                    selected: selected == item.$1,
                    onTap: () => onSelected(item.$1),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationTile extends StatelessWidget {
  const _NavigationTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryAccent : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: ListTile(
        dense: true,
        selected: selected,
        selectedTileColor: AppColors.primaryAccent.withValues(alpha: 0.12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        leading: Icon(icon, color: color, size: 19),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13,
          ),
        ),
        trailing: badgeCount > 0
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
              )
            : null,
        onTap: onTap,
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.data,
    required this.isMutating,
    required this.onNavigate,
    required this.onOrderDecision,
    required this.onRentalDecision,
  });

  final Map<String, dynamic> data;
  final bool isMutating;
  final void Function(int section, {bool initialNeedsApproval}) onNavigate;
  final Future<void> Function(Map<String, dynamic> order, {required bool accept}) onOrderDecision;
  final Future<void> Function(Map<String, dynamic> booking, {required bool accept}) onRentalDecision;

  @override
  Widget build(BuildContext context) {
    final statistics = data['statistics'] as Map<String, dynamic>? ?? {};
    final activities = data['recent_activity'] as List<dynamic>? ?? [];
    final recentOrders = data['recent_orders'] as List<dynamic>? ?? [];
    final pendingApprovals = data['pending_approvals'] as List<dynamic>? ?? [];
    final pendingRentalApprovals = data['pending_rental_approvals'] as List<dynamic>? ?? [];
    final awaitingCount = (statistics['awaiting_verification_orders'] as num?)?.toInt() ?? 0;

    final width = MediaQuery.sizeOf(context).width;
    final columns = width > 1250 ? 4 : (width >= 900 ? 3 : (width >= 460 ? 2 : 1));
    final ratio = columns == 1 ? 3.5 : 2.05;
    final pad = Responsive.pageHorizontalPadding(width);

    return ListView(
      padding: EdgeInsets.all(pad),
      children: [
        const Text('Store Overview', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text(
          'Unified ScaleVerse Studio metrics across sales, rentals, packages, and live carts.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 20),
        GridView.count(
          crossAxisCount: columns,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: ratio,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _MetricCard(
              label: 'Total Sales',
              value: formatRupiah((statistics['total_sales'] as num?) ?? 0),
              icon: Icons.payments_outlined,
              onTap: () => onNavigate(7),
            ),
            _MetricCard(
              label: 'Rental Revenue',
              value: formatRupiah((statistics['rental_revenue'] as num?) ?? 0),
              icon: Icons.event_available_outlined,
              onTap: () => onNavigate(6),
            ),
            _MetricCard(
              label: 'Pending / Perlu Approval',
              value: '${statistics['needs_approval_orders'] ?? statistics['pending_orders'] ?? 0} / ${statistics['orders'] ?? 0}',
              icon: Icons.receipt_long_outlined,
              onTap: () => onNavigate(7, initialNeedsApproval: true),
            ),
            _MetricCard(
              label: 'Pending Rentals',
              value: '${statistics['needs_approval_rentals'] ?? statistics['pending_rentals'] ?? 0} / ${statistics['rental_bookings'] ?? 0}',
              icon: Icons.schedule_outlined,
              onTap: () => onNavigate(6),
            ),
            _MetricCard(
              label: 'Products (Low Stock)',
              value: '${statistics['products'] ?? 0} (${statistics['low_stock_products'] ?? 0})',
              icon: Icons.inventory_2_outlined,
              onTap: () => onNavigate(3),
            ),
            _MetricCard(
              label: 'Packages & Dioramas',
              value: '${statistics['packages'] ?? 0}',
              icon: Icons.layers_outlined,
              onTap: () => onNavigate(5),
            ),
            _MetricCard(
              label: 'Categories',
              value: '${statistics['categories'] ?? 0}',
              icon: Icons.category_outlined,
              onTap: () => onNavigate(4),
            ),
            _MetricCard(
              label: 'Active Carts / Customers',
              value: '${statistics['active_carts'] ?? 0} / ${statistics['customers'] ?? 0}',
              icon: Icons.shopping_cart_outlined,
              onTap: () => onNavigate(1),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.qr_code_scanner, color: AppColors.primaryAccent, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Menunggu Persetujuan Pembayaran (${pendingApprovals.length + pendingRentalApprovals.length})',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                if (awaitingCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.warning),
                    ),
                    child: Text(
                      '$awaitingCount Verifikasi QRIS',
                      style: const TextStyle(color: AppColors.warning, fontSize: 10.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
            TextButton.icon(
              onPressed: () => onNavigate(7, initialNeedsApproval: true),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Lihat Semua Order'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Card(
          child: (pendingApprovals.isEmpty && pendingRentalApprovals.isEmpty)
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Semua pesanan & pembayaran QRIS sudah diproses.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : Column(
                  children: [
                    ...pendingApprovals.map((entry) {
                      final o = Map<String, dynamic>.from(entry as Map);
                      final payStatus = (o['payment_status'] as String?) ?? 'pending';
                      final isAwaiting = payStatus == 'awaiting_verification';
                      final ref = o['payment_reference'] as String?;
                      final method = ((o['payment_method'] as String?) ?? 'qris').toUpperCase();
                      final phone = o['customer_phone'] as String?;

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'ORDER ${o['order_number']} — ${o['customer_name'] ?? 'Customer'}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                                _StatusBadge(
                                  label: isAwaiting ? 'MENUNGGU VERIFIKASI' : 'MENUNGGU PEMBAYARAN',
                                  color: isAwaiting ? AppColors.warning : Colors.orangeAccent,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${formatRupiah(((o['total_amount'] as num?) ?? 0).toDouble())} • $method • ${o['items_count'] ?? 0} item'
                              '${phone != null && phone.isNotEmpty ? ' • WA: $phone' : ''}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                            ),
                            if (ref != null && ref.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Ref/Pengirim QRIS: $ref',
                                  style: const TextStyle(
                                    color: AppColors.warning,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (o['payment_proof_image'] != null &&
                                    '${o['payment_proof_image']}'.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: () => showPaymentProofDialog(
                                      context,
                                      dataUrl: o['payment_proof_image'] as String?,
                                      title: 'Bukti QRIS ${o['order_number']}',
                                      reference: ref,
                                    ),
                                    icon: const Icon(Icons.image_outlined, size: 16),
                                    label: const Text('Lihat Bukti'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                ElevatedButton.icon(
                                  onPressed: isMutating ? null : () => onOrderDecision(o, accept: true),
                                  icon: const Icon(Icons.check_circle_outline, size: 16),
                                  label: const Text('Terima / Accept'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: isMutating ? null : () => onOrderDecision(o, accept: false),
                                  icon: const Icon(Icons.cancel_outlined, size: 16, color: Colors.redAccent),
                                  label: const Text('Tolak', style: TextStyle(color: Colors.redAccent)),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.redAccent),
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                    ...pendingRentalApprovals.map((entry) {
                      final b = Map<String, dynamic>.from(entry as Map);
                      final payStatus = (b['payment_status'] as String?) ?? 'pending';
                      final isAwaiting = payStatus == 'awaiting_verification';
                      final ref = b['payment_reference'] as String?;

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'RENTAL ${b['booking_number']} — ${b['customer_name'] ?? 'Customer'}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                                ),
                                _StatusBadge(
                                  label: isAwaiting ? 'RENTAL VERIFIKASI QRIS' : 'RENTAL PENDING',
                                  color: isAwaiting ? AppColors.warning : Colors.orangeAccent,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${b['rental_item_name'] ?? 'Rental'} (${b['start_date']} → ${b['end_date']}) • ${formatRupiah(((b['total_cost'] as num?) ?? 0).toDouble())}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                            ),
                            if (ref != null && ref.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Ref/Pengirim QRIS: $ref',
                                  style: const TextStyle(
                                    color: AppColors.warning,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (b['payment_proof_image'] != null &&
                                    '${b['payment_proof_image']}'.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: () => showPaymentProofDialog(
                                      context,
                                      dataUrl: b['payment_proof_image'] as String?,
                                      title: 'Bukti QRIS ${b['booking_number']}',
                                      reference: ref,
                                    ),
                                    icon: const Icon(Icons.image_outlined, size: 16),
                                    label: const Text('Lihat Bukti'),
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                ElevatedButton.icon(
                                  onPressed: isMutating ? null : () => onRentalDecision(b, accept: true),
                                  icon: const Icon(Icons.check_circle_outline, size: 16),
                                  label: const Text('Terima Rental'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.success,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: isMutating ? null : () => onRentalDecision(b, accept: false),
                                  icon: const Icon(Icons.cancel_outlined, size: 16, color: Colors.redAccent),
                                  label: const Text('Tolak', style: TextStyle(color: Colors.redAccent)),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: Colors.redAccent),
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
        ),
        const SizedBox(height: 24),
        const Text('Recent Orders', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Card(
          child: recentOrders.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No orders placed yet.', style: TextStyle(color: AppColors.textSecondary)),
                )
              : Column(
                  children: recentOrders.map((entry) {
                    final o = entry as Map<String, dynamic>;
                    return ListTile(
                      onTap: () => onNavigate(7),
                      leading: const Icon(Icons.receipt_long_outlined, color: AppColors.primaryAccent),
                      title: Text('${o['order_number']} — ${o['customer_name'] ?? 'Customer'}'),
                      subtitle: Text(
                        '${formatRupiah((o['total_amount'] as num).toDouble())} • ${(o['status'] as String).toUpperCase()} • ${((o['payment_method'] as String?) ?? 'bank_transfer').toUpperCase()}',
                      ),
                      trailing: _StatusBadge(label: '${o['payment_status']}'),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 24),
        const Text('Recent Admin Activity', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Card(
          child: activities.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No admin activity has been recorded.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : Column(
                  children: activities.map((activity) {
                    final item = activity as Map<String, dynamic>;
                    return ListTile(
                      leading: const Icon(Icons.bolt_outlined, color: AppColors.primaryAccent),
                      title: Text(item['description'] as String? ?? 'Activity'),
                      subtitle: Text(item['admin_name'] as String? ?? 'Admin'),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, color: AppColors.primaryAccent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonitoringList extends StatelessWidget {
  const _MonitoringList({required this.data, required this.section});

  final Map<String, dynamic> data;
  final int section;

  @override
  Widget build(BuildContext context) {
    final items = data['data'] as List<dynamic>? ?? [];
    final title = section == 1 ? 'Active Carts' : 'Activity Log';
    final pad = Responsive.pageHorizontalPadding(MediaQuery.sizeOf(context).width);
    return ListView(
      padding: EdgeInsets.all(pad),
      children: [
        Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 14),
        Card(
          child: items.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(
                    child: Text('Nothing to display.', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                )
              : Column(
                  children: items.map((entry) {
                    final item = entry as Map<String, dynamic>;
                    final customer = item['customer'] as Map<String, dynamic>?;
                    final admin = item['admin'] as Map<String, dynamic>?;
                    final rowTitle = section == 1 ? (customer?['name'] ?? 'Customer') : item['description'];
                    final rowSub = section == 1
                        ? '${item['item_count']} items • ${formatRupiah((item['estimated_total'] as num?) ?? 0)}'
                        : (admin?['name'] ?? 'Admin');
                    return ListTile(
                      title: Text('$rowTitle'),
                      subtitle: Text('$rowSub'),
                      trailing: section == 1 ? _StatusBadge(label: '${item['status']}') : null,
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label, this.color});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color != null ? c.withValues(alpha: 0.14) : null,
        border: Border.all(color: color ?? AppColors.borderSubtle),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(fontSize: 10, letterSpacing: 0.5, color: c, fontWeight: color != null ? FontWeight.w700 : FontWeight.w500),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 38, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
}
