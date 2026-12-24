import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exception.dart';
import '../../core/date/jst.dart';
import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/snack.dart';
import 'notification_api.dart';
import '../../core/l10n.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// 既読にする要求を送った通知。失敗した場合だけ取り除く。
  final _sent = <int>{};

  /// 既読にできた通知（一覧の再取得を待たずに反映する）。
  final _read = <int>{};

  bool _markingAll = false;
  bool _wasActive = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // タブが選ばれるたびに取り直す（非表示のタブは TickerMode が無効になる）
    final active = TickerMode.valuesOf(context).enabled;
    if (active && !_wasActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !ref.read(notificationsProvider).isLoading) {
          ref.invalidate(notificationsProvider);
        }
      });
    }
    _wasActive = active;
  }

  /// 一括既読のAPIは無いので、1件ずつのAPIを少数ずつ並列に呼ぶ。
  Future<void> _markAll(List<int> ids) async {
    if (_markingAll) return;
    setState(() => _markingAll = true);
    final api = ref.read(apiClientProvider);
    final targets = ids.where(_sent.add).toList();
    var failed = 0;
    Object? error;
    for (var i = 0; i < targets.length && mounted; i += 4) {
      final batch = targets.sublist(i, min(i + 4, targets.length));
      var unreachable = 0;
      await Future.wait([
        for (final id in batch)
          () async {
            try {
              await api.markNotificationRead(id);
              _read.add(id);
            } catch (e) {
              _sent.remove(id);
              failed++;
              error = e;
              if (ApiException.from(e).status == null) unreachable++;
            }
          }(),
      ]);
      if (unreachable == batch.length) {
        // サーバーに届かないので残りは送らず、未読のまま失敗として数える
        final rest = targets.sublist(i + batch.length);
        _sent.removeAll(rest);
        failed += rest.length;
        break;
      }
    }
    if (!mounted) return;
    setState(() => _markingAll = false);
    if (failed > 0) {
      showSnack(
        context,
        context.l10n.markAllFailed(failed, errorMessage(context.l10n, error!)),
      );
    }
    ref.invalidate(notificationsProvider);
  }

  Future<void> _markRead(int id) async {
    if (!_sent.add(id)) return;
    try {
      await ref.read(apiClientProvider).markNotificationRead(id);
      if (!mounted) return;
      setState(() => _read.add(id));
      ref.invalidate(notificationsProvider);
    } catch (e) {
      _sent.remove(id);
      if (!mounted) return;
      showSnack(context, errorMessage(context.l10n, e));
      if (const [403, 404].contains(ApiException.from(e).status)) {
        ref.invalidate(notificationsProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(notificationsProvider);
    final unreadIds = [
      for (final n in value.value ?? const <AppNotification>[])
        if (!n.isRead && !_read.contains(n.id)) n.id,
    ];
    final list = AsyncStateView(
      value: value,
      onRefresh: () => ref.refresh(notificationsProvider.future),
      isEmpty: (list) => list.isEmpty,
      emptyMessage: context.l10n.noNotifications,
      builder: (list) => ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(Spacing.md),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final n = list[index];
          final unread = !n.isRead && !_read.contains(n.id);
          final theme = Theme.of(context);
          final text = localizedNotification(context.l10n, n);
          return AppCard(
            onTap: unread ? () => _markRead(n.id) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (unread)
                  Row(
                    children: [
                      Icon(
                        Icons.mark_email_unread,
                        size: 16,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: Spacing.xs),
                      Text(
                        context.l10n.unread,
                        style: theme.textTheme.labelLarge,
                      ),
                    ],
                  ),
                Text(
                  text.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: unread ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                Text(text.message),
                const SizedBox(height: Spacing.xs),
                Text(
                  formatDateTimeJst(n.createdAt),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          );
        },
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.notifications),
        actions: [
          if (unreadIds.isNotEmpty)
            IconButton(
              tooltip: context.l10n.markAllRead,
              icon: const Icon(Icons.done_all),
              onPressed: _markingAll ? null : () => _markAll(unreadIds),
            ),
        ],
      ),
      body: SafeArea(child: list),
    );
  }
}
