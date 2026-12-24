import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/l10n.dart';

/// 設定。アカウントの情報、規約、退会。
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final l10n = context.l10n;
    Widget link(String label, String path) => ListTile(
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(path),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
          children: [
            _Heading(l10n.account),
            ListTile(
              title: Text(l10n.email),
              subtitle: Text(user?.email ?? ''),
            ),
            ListTile(
              title: Text(l10n.nickname),
              subtitle: Text(user?.nickname ?? ''),
            ),
            const Divider(),
            link(l10n.terms, '/terms'),
            link(l10n.privacy, '/privacy'),
            ListTile(
              title: Text(l10n.licenses),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Daipetto',
              ),
            ),
            const Divider(),
            link(l10n.withdrawal, '/settings/withdrawal'),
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
