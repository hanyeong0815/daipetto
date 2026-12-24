import 'dart:io';
import 'dart:math';

import 'package:daipetto/core/router/app_router.dart';
import 'package:daipetto/core/theme/app_theme.dart';
import 'package:daipetto/features/analysis/weight_chart.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens_test.dart' show field, pumpApp, tap;
import 'support.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

/// lib/ で実際に重なる色の組。Material 部品の既定色を含む。
/// 無効状態（コントラストの対象外）とグラフの目盛り線（装飾）は含めない。
List<(String, Color, Color, double)> pairs(ColorScheme c) {
  const text = 4.5, large = 3.0;
  final card = c.surfaceContainerLowest;
  return [
    ('本文', c.onSurface, c.surface, text),
    ('カードの本文', c.onSurface, card, text),
    ('入力欄のラベル・補足', c.onSurfaceVariant, c.surface, text),
    ('カードの補足・アイコン', c.onSurfaceVariant, card, text),
    ('テキストボタン', c.primary, c.surface, text),
    ('カード内のテキストボタン', c.primary, card, text),
    ('エラー帯の再試行', c.primary, c.errorContainer, text),
    ('ダイアログ・日付選択のボタン', c.primary, c.surfaceContainerHigh, text),
    ('塗りボタン・選択中の日付・チップ・タブのアイコン', c.onPrimary, c.primary, text),
    ('入力エラー・削除ボタン', c.error, c.surface, text),
    ('カードの期限超過・削除', c.error, card, text),
    ('エラー表示', c.onErrorContainer, c.errorContainer, text),
    ('お知らせ表示', c.onSurface, c.secondaryContainer, text),
    ('接種予定の日付・アイコンのタイル', c.onSecondaryContainer, c.secondaryContainer, text),
    ('確認の枠（チェック済み）', c.primary, c.secondaryContainer, large),
    (
      '中立のラベル・完了の日付・確認済みのアイコン',
      c.onSurfaceVariant,
      c.surfaceContainerHighest,
      text,
    ),
    ('超過のラベル', c.onError, c.error, text),
    ('未読の通知の行・ラベル', c.onSecondaryContainer, c.secondaryContainer, text),
    ('画面の見出し・あいさつ', c.primary, c.surface, text),
    ('面の上の入力欄の枠', c.outline, card, large),
    ('ダイアログの見出し', c.onSurface, c.surfaceContainerHigh, text),
    ('ダイアログの本文・日付選択の年月', c.onSurfaceVariant, c.surfaceContainerHigh, text),
    ('メニュー・選択中のタブ名', c.onSurface, c.surfaceContainer, text),
    ('未選択のタブ', c.onSurfaceVariant, c.surfaceContainer, text),
    ('絞り込みシートの本文', c.onSurface, c.surfaceContainerLow, text),
    ('絞り込みシートのチップ', c.onSurfaceVariant, c.surfaceContainerLow, text),
    ('スナックバー', c.onInverseSurface, c.inverseSurface, text),
    ('未読アイコン・グラフの線', c.primary, card, large),
    ('入力欄の枠', c.outline, c.surface, large),
  ];
}

const analysis = '/api/v1/analysis/pets/1';

FakeAdapter server() => FakeAdapter(
  (RequestOptions r) => switch (r.path) {
    '/api/v1/users/me' => me(role: 'ROLE_SYSTEM_ADMIN'),
    '/api/v1/pets' => ok([
      {'id': 1, 'name': 'モモ', 'petType': 'DOG', 'weight': 4.3},
    ]),
    '/api/v1/pets/1' => ok({'id': 1, 'name': 'モモ', 'petType': 'DOG'}),
    '/api/v1/pets/1/health-records' => ok([
      {'healthRecordId': 1, 'recordedDate': '2026-12-01', 'symptom': '咳'},
    ]),
    '/api/v1/pets/1/vaccinations' => ok([
      {
        'vaccinationId': 1,
        'vaccineName': '狂犬病',
        'scheduledDate': '2020-01-01',
        'completedDate': null,
        'status': 'SCHEDULED',
      },
    ]),
    '/api/v1/notifications' => ok([
      {
        'notificationId': 1,
        'title': '接種のお知らせ',
        'message': '本文',
        'isRead': false,
        'createdAt': '2026-05-20T10:00:00+09:00',
      },
    ]),
    '$analysis/weight' => ok({
      'points': [
        {'date': '2026-05-01', 'weight': 4.3},
        {'date': '2026-05-10', 'weight': 4.5},
      ],
      'summary': {'latest': 4.5, 'change': 0.2, 'changeRate': 4.7},
    }),
    '$analysis/health-score' => ok({
      'score': null,
      'grade': 'NO_DATA',
      'period': {'from': '2026-11-01', 'to': '2026-11-30'},
      'factors': <Object>[],
    }),
    '$analysis/vaccination/next' => ok({'items': <Object>[]}),
    '/api/v1/admin/users' => ok({
      'content': <Object>[],
      'totalElements': 0,
      'totalPages': 0,
    }),
    _ => tokens(1),
  },
);

void main() {
  for (final brightness in Brightness.values) {
    test('使っている色の組がコントラストの基準を満たす（${brightness.name}）', () {
      final scheme = buildTheme(brightness).colorScheme;
      expect(scheme.brightness, brightness);
      expect(
        buildTheme(brightness).datePickerTheme.subHeaderForegroundColor,
        scheme.onSurfaceVariant,
      );
      for (final (name, fg, bg, limit) in pairs(scheme)) {
        expect(contrast(fg, bg), greaterThanOrEqualTo(limit), reason: name);
      }
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('選択中のチップは強調色で塗り、文字も切り替わる: $brightness', (tester) async {
      final theme = buildTheme(brightness);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Row(
              children: [
                for (final on in [true, false])
                  ChoiceChip(
                    label: Text('$on'),
                    selected: on,
                    onSelected: (_) {},
                  ),
              ],
            ),
          ),
        ),
      );
      Color? textColor(String label) => tester
          .renderObject<RenderParagraph>(find.text(label))
          .text
          .style
          ?.color;
      final colors = theme.colorScheme;
      expect(theme.chipTheme.selectedColor, colors.primary);
      expect(textColor('true'), colors.onPrimary);
      expect(textColor('false'), colors.onSurface);
    });
  }

  test('起動画面の背景色はテーマの背景色と同じ', () {
    String hex(Brightness b) =>
        buildTheme(b).colorScheme.surface
            .toARGB32()
            .toRadixString(16)
            .substring(2)
            .toUpperCase();
    for (final (dir, b) in [
      ('values', Brightness.light),
      ('values-night', Brightness.dark),
    ]) {
      expect(
        File('android/app/src/main/res/$dir/colors.xml').readAsStringSync(),
        contains('#${hex(b)}'),
      );
    }

    // 色は light, dark の順。成分は 0xRR 形式
    final ios = File(
      'ios/Runner/Assets.xcassets/LaunchBackground.colorset/Contents.json',
    ).readAsStringSync();
    String component(String name, int index) =>
        RegExp('"$name" : "0x(..)"').allMatches(ios).elementAt(index)[1]!;
    for (final (i, b) in [Brightness.light, Brightness.dark].indexed) {
      expect(
        ['red', 'green', 'blue'].map((name) => component(name, i)).join(),
        hex(b),
      );
    }
  });

  testWidgets('端末の明暗を切り替えても画面と入力を保ち、バーのアイコンも変わる', (tester) async {
    await pumpApp(tester, server());
    await tester.enterText(field('メールアドレス'), 'a@example.com');

    for (final (brightness, icons) in [
      (Brightness.dark, Brightness.light),
      (Brightness.light, Brightness.dark),
    ]) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await tester.pumpAndSettle();
      final element = tester.element(field('メールアドレス'));
      expect(Theme.of(element).brightness, brightness);
      expect(find.text('a@example.com'), findsOneWidget);
      final style = SystemChrome.latestStyle!;
      expect(style.statusBarIconBrightness, icons);
      expect(style.systemNavigationBarIconBrightness, icons);
    }
  });

  testWidgets('ダークで主な画面・日付選択・ダイアログを表示できる', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await pumpApp(tester, server(), refreshToken: 'refresh0');
    final router = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    ).read(routerProvider);

    for (final (path, shown) in [
      ('/home', find.text('モモ')),
      ('/pets', find.text('モモ')),
      ('/notifications', find.text('接種のお知らせ')),
      ('/settings', find.text('利用規約')),
      ('/settings/withdrawal', find.text('退会')),
      ('/terms', find.text('第1条（適用）')),
      ('/privacy', find.text('1. 利用目的と取得する情報')),
      ('/admin/users', find.text('ユーザー管理')),
      ('/pets/1', find.text('モモ')),
      ('/pets/1/health', find.text('症状: 咳')),
      ('/pets/1/vaccinations', find.text('狂犬病')),
      ('/pets/1/analysis', find.byType(WeightChart)),
      ('/pets/new', find.text('生年月日')),
    ]) {
      router.go(path);
      await tester.pumpAndSettle();
      expect(shown, findsWidgets, reason: path);
      expect(Theme.of(tester.element(shown.first)).brightness, Brightness.dark);
    }

    await tap(tester, find.text('生年月日'));
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('ダークでログイン・会員登録と確認ダイアログを表示できる', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await pumpApp(tester, server(), refreshToken: 'refresh0');

    await tap(tester, find.byTooltip('アカウントメニュー'));
    await tap(tester, find.text('ログアウト'));
    expect(find.byType(AlertDialog), findsOneWidget);
    await tap(tester, find.widgetWithText(FilledButton, 'ログアウト'));
    expect(field('メールアドレス'), findsOneWidget);
    await tap(tester, find.text('アカウントをお持ちでない方は会員登録'));
    expect(field('ニックネーム'), findsOneWidget);
  });
}
