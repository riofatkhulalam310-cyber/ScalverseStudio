import 'package:flutter/material.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/repositories/notification_repository.dart';

class NotificationsScreen extends StatefulWidget {
  final AppServices services;
  final VoidCallback? onNavigateOrders;
  final VoidCallback? onNavigateRentals;

  const NotificationsScreen({
    super.key,
    required this.services,
    this.onNavigateOrders,
    this.onNavigateRentals,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _loading = true;
  bool _markingAll = false;
  String? _error;
  List<AppNotificationModel> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final feed = await widget.services.notificationRepository.fetchNotifications();
      if (!mounted) return;
      widget.services.unreadNotifications.value = feed.unreadCount;
      setState(() {
        _items = feed.notifications;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _markAllRead() async {
    setState(() => _markingAll = true);
    try {
      await widget.services.notificationRepository.markAllAsRead();
      if (!mounted) return;
      widget.services.unreadNotifications.value = 0;
      setState(() {
        _items = _items
            .map((n) => AppNotificationModel(
                  id: n.id,
                  type: n.type,
                  title: n.title,
                  message: n.message,
                  referenceType: n.referenceType,
                  referenceId: n.referenceId,
                  isRead: true,
                  createdAt: n.createdAt,
                ))
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _onTapItem(AppNotificationModel item) async {
    if (!item.isRead) {
      try {
        await widget.services.notificationRepository.markAsRead(item.id);
        final nextUnread = (widget.services.unreadNotifications.value - 1).clamp(0, 999);
        widget.services.unreadNotifications.value = nextUnread;
        if (mounted) {
          setState(() {
            _items = _items
                .map((n) => n.id == item.id
                    ? AppNotificationModel(
                        id: n.id,
                        type: n.type,
                        title: n.title,
                        message: n.message,
                        referenceType: n.referenceType,
                        referenceId: n.referenceId,
                        isRead: true,
                        createdAt: n.createdAt,
                      )
                    : n)
                .toList();
          });
        }
      } catch (_) {}
    }
    if (!mounted) return;
    if (item.referenceType?.toLowerCase() == 'order' && widget.onNavigateOrders != null) {
      Navigator.pop(context);
      widget.onNavigateOrders!();
    } else if ((item.referenceType?.toLowerCase().contains('rental') ?? false) &&
        widget.onNavigateRentals != null) {
      Navigator.pop(context);
      widget.onNavigateRentals!();
    }
  }

  IconData _iconFor(String type) {
    if (type.contains('shipped')) return Icons.local_shipping_outlined;
    if (type.contains('paid') || type.contains('payment')) return Icons.qr_code_2;
    if (type.contains('cancel')) return Icons.cancel_outlined;
    if (type.contains('rental')) return Icons.camera_alt_outlined;
    return Icons.notifications_active_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pusat Notifikasi', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (_items.any((e) => !e.isRead))
            TextButton.icon(
              onPressed: _markingAll ? null : _markAllRead,
              icon: const Icon(Icons.done_all, size: 16),
              label: Text(_markingAll ? 'Menyimpan...' : 'Tandai Semua Dibaca'),
            ),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(height: 12),
                          ElevatedButton(onPressed: _load, child: const Text('Coba Lagi')),
                        ],
                      ),
                    ),
                  )
                : _items.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          Icon(Icons.notifications_none, size: 54, color: AppColors.textSecondary),
                          SizedBox(height: 12),
                          Center(
                            child: Text(
                              'Belum ada notifikasi saat ini.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final n = _items[index];
                          return InkWell(
                            onTap: () => _onTapItem(n),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: n.isRead
                                    ? AppColors.surface
                                    : AppColors.primaryAccent.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: n.isRead
                                      ? AppColors.borderSubtle
                                      : AppColors.primaryAccent.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceElevated,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      _iconFor(n.type),
                                      color: n.isRead ? AppColors.textSecondary : AppColors.primaryAccent,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                n.title,
                                                style: TextStyle(
                                                  fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                                                  fontSize: 13.5,
                                                ),
                                              ),
                                            ),
                                            if (!n.isRead)
                                              Container(
                                                width: 8,
                                                height: 8,
                                                decoration: const BoxDecoration(
                                                  color: AppColors.primaryAccent,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          n.message,
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12.5,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          formatDateShort(n.createdAt),
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
