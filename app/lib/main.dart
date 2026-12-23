import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/session/session.dart';

void main() {
  final String baseUrl;
  try {
    baseUrl = resolveApiBaseUrl();
  } on StateError catch (e) {
    // 設定不備のリリースビルドは、理由を画面に出して止める
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(e.message),
            ),
          ),
        ),
      ),
    );
    return;
  }
  runApp(
    ProviderScope(
      // 失敗した Provider の自動再試行はしない（画面の再試行ボタンで行う）
      retry: (_, _) => null,
      overrides: [apiBaseUrlProvider.overrideWithValue(baseUrl)],
      child: const DaipettoApp(),
    ),
  );
}
