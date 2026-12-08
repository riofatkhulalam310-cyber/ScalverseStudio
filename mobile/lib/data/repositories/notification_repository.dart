import '../../core/network/api_client.dart';

class AppNotificationModel {
  final int id;
  final String type;
  final String title;
  final String message;
  final String? referenceType;
  final int? referenceId;
  final bool isRead;
  final String? createdAt;

  AppNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.referenceType,
    this.referenceId,
    required this.isRead,
    this.createdAt,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    return AppNotificationModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      type: json['type']?.toString() ?? 'info',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      referenceType: json['reference_type']?.toString(),
      referenceId: json['reference_id'] != null
          ? int.tryParse(json['reference_id'].toString())
          : null,
      isRead: json['is_read'] == true || json['is_read'] == 1,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class NotificationFeedResult {
  final int unreadCount;
  final List<AppNotificationModel> notifications;

  NotificationFeedResult({
    required this.unreadCount,
    required this.notifications,
  });
}

class NotificationRepository {
  final ApiClient _api;
  NotificationRepository(this._api);

  Future<NotificationFeedResult> fetchNotifications() async {
    final res = await _api.get('/notifications');
    final data = (res['data'] as Map<String, dynamic>?) ?? {};
    final list = (data['notifications'] as List?) ?? [];
    return NotificationFeedResult(
      unreadCount: int.tryParse(data['unread_count']?.toString() ?? '0') ?? 0,
      notifications: list
          .whereType<Map<String, dynamic>>()
          .map(AppNotificationModel.fromJson)
          .toList(),
    );
  }

  Future<void> markAsRead(int id) async {
    await _api.patch('/notifications/$id/read');
  }

  Future<void> markAllAsRead() async {
    await _api.post('/notifications/read-all');
  }
}
