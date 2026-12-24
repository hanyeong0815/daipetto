import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/notifications/notification_api.dart';
import '../l10n.dart';

/// 下部ナビゲーションを持つ枠。タブごとに画面の状態を保持する。
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread =
        ref
            .watch(notificationsProvider)
            .value
            ?.where((n) => !n.isRead)
            .length ??
        0;
    // 件数は読み上げにも含める
    Widget badge(IconData icon) => unread == 0
        ? Icon(icon)
        : Semantics(
            label: context.l10n.unreadCount(unread),
            excludeSemantics: true,
            // 拡大しすぎると数字がアイコンを隠す
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Badge(label: Text('$unread'), child: Icon(icon)),
            ),
          );
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: context.l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.pets_outlined),
            selectedIcon: const Icon(Icons.pets),
            label: context.l10n.navPets,
          ),
          NavigationDestination(
            icon: badge(Icons.notifications_outlined),
            selectedIcon: badge(Icons.notifications),
            label: context.l10n.notifications,
          ),
        ],
      ),
    );
  }
}
