import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../session/session.dart';
import 'confirm_dialog.dart';

/// AppBar の actions に置くアカウントメニュー（ユーザー管理・設定・ログアウト）。
class AccountMenu extends ConsumerWidget {
  const AccountMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(
      sessionProvider.select((s) => s.user?.isSystemAdmin ?? false),
    );
    return PopupMenuButton<String>(
      tooltip: 'アカウントメニュー',
      icon: const Icon(Icons.account_circle_outlined),
      onSelected: (value) async {
        if (value == 'users') {
          await context.push('/admin/users');
          return;
        }
        if (value == 'settings') {
          await context.push('/settings');
          return;
        }
        final session = ref.read(sessionProvider.notifier);
        if (await showConfirmDialog(
          context,
          title: 'ログアウトしますか？',
          okLabel: 'ログアウト',
        )) {
          await session.logout();
        }
      },
      itemBuilder: (context) => [
        if (isAdmin) const PopupMenuItem(value: 'users', child: Text('ユーザー管理')),
        const PopupMenuItem(value: 'settings', child: Text('設定')),
        const PopupMenuItem(value: 'logout', child: Text('ログアウト')),
      ],
    );
  }
}
