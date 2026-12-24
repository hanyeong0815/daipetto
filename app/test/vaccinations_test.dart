import 'dart:async';

import 'package:daipetto/core/date/jst.dart';
import 'package:daipetto/core/theme/app_theme.dart';
import 'package:daipetto/features/analysis/analysis_api.dart';
import 'package:daipetto/features/notifications/notification_api.dart';
import 'package:daipetto/features/vaccinations/vaccination_api.dart';
import 'package:daipetto/features/vaccinations/vaccination_screen.dart';
import 'package:dio/dio.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const path = '/api/v1/pets/1/vaccinations';
const next = '/api/v1/analysis/pets/1/vaccination/next';

String day(int offset) => formatDate(todayJst().add(Duration(days: offset)));

Map<String, dynamic> item(
  int id,
  String name,
  String date, {
  String status = 'SCHEDULED',
  String? completed,
}) => {
  'vaccinationId': id,
  'vaccineName': name,
  'scheduledDate': date,
  'completedDate': completed,
  'status': status,
};

Future<void> pump(
  WidgetTester tester,
  FakeAdapter adapter, {
  double textScale = 1,
  Size size = const Size(360, 640),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: fakeOverrides(adapter, MemoryTokenStore()),
      child: MaterialApp(
        theme: buildTheme(),
        locale: const Locale('ja'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const VaccinationScreen(petId: 1),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RequestOptions> writes = [];

FakeAdapter server(
  List<Map<String, dynamic>> items, {
  FutureOr<ResponseBody> Function()? write,
}) => FakeAdapter((request) {
  if (request.method == 'GET') {
    return request.path == next ? ok({'items': <Object>[]}) : ok(items);
  }
  writes.add(request);
  return write?.call() ?? ok();
});

Finder button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.bySubtype<ButtonStyleButton>(),
);

/// [index] 番目の「⋮」を開いて [label] を選ぶ。
Future<void> menu(WidgetTester tester, String label, {int index = 0}) async {
  await tap(tester, find.byType(PopupMenuButton<VoidCallback>).at(index));
  await tap(tester, find.widgetWithText(PopupMenuItem<VoidCallback>, label));
}

/// 画面を別の画面に差し替える（ログアウトなどで離れた状態）。
Future<void> leave(WidgetTester tester) async {
  unawaited(
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
  );
  await tester.pumpAndSettle();
}

/// 他の画面が表示中のものとして購読し続ける。
Future<void> watchDependents(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(VaccinationScreen)),
  );
  container.listen(vaccinationsProvider(1), (_, _) {});
  container.listen(nextVaccinationsProvider(1), (_, _) {});
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => writes = []);

  testWidgets('状態ごとに分け、残り日数と操作を表示する', (tester) async {
    // すべての行を作るために縦長にする
    await pump(
      tester,
      server([
        item(1, '先', day(3)),
        item(2, '超過', day(-2)),
        item(3, '当日', day(0)),
        item(4, '済', day(-9), status: 'COMPLETED', completed: day(-8)),
        item(5, '止', day(5), status: 'CANCELLED'),
      ]),
      size: const Size(360, 1600),
    );

    for (final text in ['ワクチン接種予定', '予定', '完了', '中止', '今日', 'あと3日', '2日超過']) {
      expect(find.text(text), findsWidgets);
    }
    expect(
      tester.getTopLeft(find.text('超過')).dy,
      lessThan(tester.getTopLeft(find.text('当日')).dy),
    );
    expect(
      tester.getTopLeft(find.text('当日')).dy,
      lessThan(tester.getTopLeft(find.text('先')).dy),
    );
    expect(button('接種完了'), findsNWidgets(3));
    expect(button('再登録'), findsOneWidget);
    // 中止と削除は1件ごとの「⋮」にまとめる
    expect(find.byType(PopupMenuButton<VoidCallback>), findsNWidgets(5));
    expect(find.text('削除'), findsNothing);
    await tap(tester, find.byTooltip('超過の操作'));
    expect(find.text('中止'), findsWidgets);
    expect(find.text('削除'), findsOneWidget);
  });

  testWidgets('空の状態と、エラーからの再試行', (tester) async {
    var fail = true;
    await pump(
      tester,
      FakeAdapter(
        (_) => fail ? apiError(500, 'SERVER-001', '失敗しました。') : ok([]),
      ),
    );
    expect(find.text('失敗しました。'), findsOneWidget);

    fail = false;
    await tap(tester, find.text('再試行'));
    expect(find.textContaining('ワクチン接種予定はまだありません。'), findsOneWidget);
  });

  testWidgets('登録は検証して送り、二度押しは一度、失敗は入力を残す', (tester) async {
    var response = Completer<ResponseBody>();
    await pump(tester, server([], write: () => response.future));
    await tap(tester, find.text('予定を追加'));
    final name = find.widgetWithText(TextFormField, 'ワクチン名（必須）');
    final submit = find.widgetWithText(FilledButton, '登録');

    await tester.enterText(name, '　 ');
    await tap(tester, submit);
    expect(find.text('ワクチン名を入力してください。'), findsOneWidget);
    await tester.enterText(name, 'a' * 101);
    await tap(tester, submit);
    expect(find.text('ワクチン名は100文字以内で入力してください。'), findsOneWidget);
    expect(writes, isEmpty);

    await tester.enterText(name, ' 狂犬病 ');
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 100));
    expect(writes.single.path, path);
    expect(writes.single.data, {'vaccineName': '狂犬病', 'scheduledDate': day(0)});
    response.complete(apiError(400, 'VALIDATION-001', '入力が不正です。'));
    await tester.pumpAndSettle();
    expect(find.text('入力が不正です。'), findsOneWidget);
    expect(find.text(' 狂犬病 '), findsOneWidget);

    response = Completer()..complete(ok());
    await tap(tester, submit);
    expect(writes, hasLength(2));
    expect(find.text('予定を登録しました。'), findsOneWidget);
    expect(find.widgetWithText(AppBar, 'ワクチン接種予定'), findsOneWidget);
  });

  testWidgets('接種完了は今日を既定に送る', (tester) async {
    await pump(tester, server([item(1, '混合', day(3))]));
    await tap(tester, button('接種完了'));
    await tap(tester, button('接種完了').last);

    expect(writes.single.path, '/api/v1/vaccinations/1/complete');
    expect(writes.single.data, {'completedDate': day(0)});
  });

  testWidgets('中止は確認し、409はメッセージを出して取り直す', (tester) async {
    final adapter = server([
      item(1, '混合', day(3)),
    ], write: () => apiError(409, 'VACCINATION-003', '状態を変更できません。'));
    await pump(tester, adapter);

    await menu(tester, '中止');
    await tap(tester, button('キャンセル'));
    expect(writes, isEmpty);

    await menu(tester, '中止');
    await tap(tester, find.widgetWithText(FilledButton, '中止する'));
    expect(writes.single.path, '/api/v1/vaccinations/1/cancel');
    expect(find.text('状態を変更できません。'), findsOneWidget);
    expect(adapter.count(path), 2);
  });

  testWidgets('再登録と削除を送る', (tester) async {
    await pump(tester, server([item(5, '止', day(5), status: 'CANCELLED')]));

    await tap(tester, button('再登録'));
    await tap(tester, button('再登録').last);
    expect(writes.last.path, '/api/v1/vaccinations/5/reschedule');
    expect(writes.last.data, {'scheduledDate': day(0)});

    await menu(tester, '削除');
    await tap(tester, find.widgetWithText(FilledButton, '削除する'));
    expect(writes.last.method, 'DELETE');
    expect(writes.last.path, '/api/v1/vaccinations/5');
  });

  testWidgets('削除したら通知を取り直す', (tester) async {
    final adapter = server([item(1, '混合', day(3))]);
    await pump(tester, adapter);
    ProviderScope.containerOf(tester.element(find.byType(VaccinationScreen)))
        .listen(notificationsProvider, (_, _) {});
    await tester.pumpAndSettle();
    final before = adapter.count('/api/v1/notifications');
    expect(before, 1);

    await menu(tester, '削除');
    await tap(tester, find.widgetWithText(FilledButton, '削除する'));
    expect(adapter.count('/api/v1/notifications'), before + 1);
  });

  final writeActions = <String, Future<void> Function(WidgetTester)>{
    '登録': (tester) async {
      await tap(tester, find.text('予定を追加'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'ワクチン名（必須）'),
        '狂犬病',
      );
      await tester.tap(find.widgetWithText(FilledButton, '登録'));
    },
    '接種完了': (tester) async {
      await tap(tester, button('接種完了').first);
      await tester.tap(button('接種完了').last);
    },
    '中止': (tester) async {
      await menu(tester, '中止');
      await tester.tap(find.widgetWithText(FilledButton, '中止する'));
    },
    '再登録': (tester) async {
      await tap(tester, button('再登録'));
      await tester.tap(button('再登録').last);
    },
    '削除': (tester) async {
      await menu(tester, '削除');
      await tester.tap(find.widgetWithText(FilledButton, '削除する'));
    },
  };
  for (final MapEntry(key: name, value: start) in writeActions.entries) {
    for (final left in [false, true]) {
      testWidgets('$nameの後は関連データを取り直す（画面を離れた: $left）', (tester) async {
        final response = Completer<ResponseBody>();
        final adapter = server([
          item(1, '混合', day(3)),
          item(5, '止', day(5), status: 'CANCELLED'),
        ], write: () => response.future);
        await pump(tester, adapter, size: const Size(360, 1600));
        await watchDependents(tester);
        final lists = adapter.count(path);
        final nexts = adapter.count(next);

        await start(tester);
        await tester.pump(const Duration(milliseconds: 500));
        expect(writes, hasLength(1));
        if (left) await leave(tester);
        response.complete(ok());
        await tester.pumpAndSettle();

        // 一覧のパスは登録の POST も数える
        expect(adapter.count(path), lists + 1 + (name == '登録' ? 1 : 0));
        expect(adapter.count(next), nexts + 1);
      });
    }
  }

  testWidgets('操作中は戻れない', (tester) async {
    final response = Completer<ResponseBody>();
    await pump(
      tester,
      server([item(1, '混合', day(3))], write: () => response.future),
    );
    final scope = find.descendant(
      of: find.byType(VaccinationScreen),
      matching: find.byWidgetPredicate((w) => w is PopScope),
    );
    bool canPop() => (tester.widget(scope) as PopScope).canPop;
    expect(canPop(), isTrue);

    await menu(tester, '削除');
    await tester.tap(find.widgetWithText(FilledButton, '削除する'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(canPop(), isFalse);

    response.complete(ok());
    await tester.pumpAndSettle();
    expect(canPop(), isTrue);
  });

  testWidgets('文字サイズ2倍でもはみ出さない', (tester) async {
    await pump(tester, server([item(1, 'ワ' * 100, day(-100))]), textScale: 2);
    expect(tester.takeException(), isNull);
    await tap(tester, find.text('予定を追加'));
    await tap(tester, find.widgetWithText(FilledButton, '登録'));
    expect(tester.takeException(), isNull);
  });
}
