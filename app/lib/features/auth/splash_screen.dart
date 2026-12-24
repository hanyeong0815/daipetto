import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/session/session.dart';
import '../../core/theme/app_theme.dart';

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
              ? const CircularProgressIndicator(semanticsLabel: '読み込み中')
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.message ?? '', textAlign: TextAlign.center),
                      const SizedBox(height: Spacing.md),
                      FilledButton(
                        onPressed: session.retry,
                        child: const Text('再試行'),
                      ),
                      TextButton(
                        onPressed: session.logout,
                        child: const Text('ログアウト'),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
