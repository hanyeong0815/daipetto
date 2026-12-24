import 'dart:io';

import 'package:daipetto/core/theme/app_theme.dart';
import 'package:daipetto/features/settings/settings_screen.dart';
import 'package:daipetto/l10n/app_localizations.dart';
import 'package:daipetto/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  // テストの既定フォントは字幅が違うので、同梱フォントで測る
  setUpAll(() async {
    for (final family in ['LINESeedJP', 'LINESeedKR']) {
      final loader = FontLoader(family);
      for (final weight in ['Regular', 'Bold']) {
        loader.addFont(
          File('assets/fonts/$family-$weight.ttf')
              .readAsBytes()
              .then(ByteData.sublistView),
        );
      }
      await loader.load();
    }
  });

  for (final korean in [false, true]) {
    testWidgets('文字サイズ2倍でも、日付選択の2桁の日付が欠けない（韓国語: $korean）', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light, korean),
          home: const Scaffold(),
        ),
      );
      showDatePicker(
        context: tester.element(find.byType(Scaffold)),
        builder: datePickerBuilder,
        initialDate: DateTime(2026, 12, 24),
        // 今日のマスは枠の分だけ狭いので、幅の広い日を今日にして測る
        currentDate: DateTime(2026, 12, 25),
        firstDate: DateTime(2026),
        lastDate: DateTime(2027),
      );
      await tester.pumpAndSettle();
      for (var day = 10; day <= 31; day++) {
        final text = tester.renderObject<RenderParagraph>(find.text('$day'));
        expect(
          text.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(text.constraints.maxWidth),
          reason: '$day',
        );
      }
    });
  }

  testWidgets('設定のライセンス一覧に同梱フォントと絵が載る', (tester) async {
    app.registerAssetLicenses();
    await tester.pumpWidget(
      ProviderScope(
        overrides: fakeOverrides(FakeAdapter((_) => ok()), MemoryTokenStore()),
        child: MaterialApp(
          locale: const Locale('ja'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ライセンス'));
    // 一覧の読み込みは実際のファイルを読む
    for (var i = 0; i < 50 && find.text('LINE Seed').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final list = find.byType(Scrollable);
      if (list.evaluate().isNotEmpty) {
        await tester.drag(
          list.last,
          const Offset(0, -300),
          warnIfMissed: false,
        );
      }
    }
    expect(find.text('LINE Seed'), findsOneWidget);
    expect(find.text('Fluent Emoji'), findsOneWidget);
  });
}
