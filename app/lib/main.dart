import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
        darkTheme: ThemeData.dark(),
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
  // ジェスチャーバーの下まで背景を描く（Android 15 以降の標準に合わせる。
  // 指定しないと、それより前の Android では下端が黒く残る）
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  registerAssetLicenses();
  runApp(
    ProviderScope(
      // 失敗した Provider の自動再試行はしない（画面の再試行ボタンで行う）
      retry: (_, _) => null,
      overrides: [apiBaseUrlProvider.overrideWithValue(baseUrl)],
      child: const DaipettoApp(),
    ),
  );
}

/// 同梱したフォントと絵のライセンスを、ライセンス一覧（設定）に載せる。
void registerAssetLicenses() => LicenseRegistry.addLicense(() async* {
  for (final (name, path) in [
    ('LINE Seed', 'assets/fonts/OFL.txt'),
    ('Fluent Emoji', 'assets/pets/LICENSE.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString(path));
  }
});
