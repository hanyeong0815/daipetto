import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/session/session.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['notificationId'] as int,
        title: json['title'] as String,
        message: json['message'] as String,
        isRead: json['isRead'] as bool,
        createdAt: json['createdAt'] as String,
      );

  final int id;
  final String title;
  final String message;
  final bool isRead;

  /// オフセット付きの日時。表示は `formatDateTimeJst` を使う。
  final String createdAt;
}

final notificationsProvider = FutureProvider.autoDispose<List<AppNotification>>(
  (ref) => ref
      .watch(apiClientProvider)
      .get(
        '/api/v1/notifications',
        (data) => [
          for (final json in data as List)
            AppNotification.fromJson(json as Map<String, dynamic>),
        ],
      ),
);

extension NotificationApi on ApiClient {
  Future<void> markNotificationRead(int id) =>
      patch('/api/v1/notifications/$id/read', (_) {});
}
