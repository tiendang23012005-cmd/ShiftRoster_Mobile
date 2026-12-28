import '../../../core/api_client.dart';
import 'notification_models.dart';

class NotificationApi {
  NotificationApi(this.client);

  final ApiClient client;

  Future<List<NotificationModel>> getNotifications() async {
    final response = await client.dio.get(
      '/notifications',
    );

    final items = response.data as List;

    return items
        .map(
          (item) => NotificationModel.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();
  }

  Future<int> getUnreadCount() async {
    final response = await client.dio.get(
      '/notifications/unread-count',
    );

    return (response.data['unreadCount'] as num).toInt();
  }

  Future<String> markAsRead(int id) async {
    final response = await client.dio.put(
      '/notifications/$id/read',
    );

    return response.data['message'] as String? ??
        'Đã đánh dấu thông báo đã đọc.';
  }

  Future<String> markAllAsRead() async {
    final response = await client.dio.put(
      '/notifications/read-all',
    );

    return response.data['message'] as String? ??
        'Đã đọc tất cả thông báo.';
  }
}
