import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/l10n.dart';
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

/// サーバーが日本語で作る接種リマインダーを端末の言語にする。
/// 形が違うもの、ペット名とワクチン名の区切りが一つに決まらないものは、そのまま出す。
({String title, String message}) localizedNotification(
  AppLocalizations l10n,
  AppNotification notification,
) {
  var (:title, :message) = (
    title: notification.title,
    message: notification.message,
  );
  if (l10n.localeName == 'ja') return (title: title, message: message);
  final ja = lookupAppLocalizations(const Locale('ja'));
  if (title == ja.reminderTitle) title = l10n.reminderTitle;
  // 日本語の ARB の文面（サーバーの形式と同じ）から読み取りの形を作る
  final template = ja.reminderMessage('\x01', '\x02', '\x03');
  // ペット名とワクチン名の区切りの助詞。名前に含まれると分け方が一つに決まらない
  final particle = template.substring(
    template.indexOf('\x01') + 1,
    template.indexOf('\x02'),
  );
  final name = '([^$particle]+)';
  final pattern = RegExp.escape(template)
      .replaceFirst('\x01', name)
      .replaceFirst('\x02', name)
      .replaceFirst('\x03', r'(\d{4}-\d{2}-\d{2})');
  if (RegExp('^$pattern\$').firstMatch(message) case final match?) {
    message = l10n.reminderMessage(match[1]!, match[2]!, match[3]!);
  }
  return (title: title, message: message);
}

extension NotificationApi on ApiClient {
  Future<void> markNotificationRead(int id) =>
      patch('/api/v1/notifications/$id/read', (_) {});
}
