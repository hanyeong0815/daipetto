import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../session/session.dart';
import 'confirm_dialog.dart';
import '../l10n.dart';

/// AppBar の actions に置くアカウントメニュー（ユーザー管理・設定・ログアウト）。
class AccountMenu extends ConsumerWidget {
  const AccountMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(
      sessionProvider.select((s) => s.user?.isSystemAdmin ?? false),
    );
    return PopupMenuButton<String>(
      tooltip: context.l10n.accountMenu,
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
          title: context.l10n.logoutTitle,
          okLabel: context.l10n.logout,
        )) {
          await session.logout();
        }
      },
      itemBuilder: (context) => [
        if (isAdmin)
          PopupMenuItem(
            value: 'users',
            child: Text(context.l10n.userManagement),
          ),
        PopupMenuItem(value: 'settings', child: Text(context.l10n.settings)),
        PopupMenuItem(value: 'logout', child: Text(context.l10n.logout)),
      ],
    );
  }
}
