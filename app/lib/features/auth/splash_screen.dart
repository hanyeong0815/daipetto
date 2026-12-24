import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';
import '../../core/l10n.dart';

/// 起動時の復元中と、通信できないときの再試行画面。
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(sessionProvider);
    final session = ref.read(sessionProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: state.status != SessionStatus.offline
              ? CircularProgressIndicator(semanticsLabel: context.l10n.loading)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        state.message(context.l10n) ?? '',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: Spacing.md),
                      FilledButton(
                        onPressed: session.retry,
                        child: Text(context.l10n.retry),
                      ),
                      TextButton(
                        onPressed: session.logout,
                        child: Text(context.l10n.logout),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
