import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';

/// 設定。アカウントの情報、規約、退会。
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    Widget link(String label, String path) => ListTile(
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(path),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          children: [
            const _Heading('アカウント'),
            ListTile(
              title: const Text('メールアドレス'),
              subtitle: Text(user?.email ?? ''),
            ),
            ListTile(
              title: const Text('ニックネーム'),
              subtitle: Text(user?.nickname ?? ''),
            ),
            const Divider(),
            link('利用規約', '/terms'),
            link('プライバシーポリシー', '/privacy'),
            const Divider(),
            link('退会', '/settings/withdrawal'),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}
