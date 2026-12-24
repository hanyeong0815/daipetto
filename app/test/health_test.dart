import 'dart:async';

import 'package:daipetto/core/date/jst.dart';
import 'package:daipetto/core/theme/app_theme.dart';
import 'package:daipetto/features/analysis/analysis_api.dart';
import 'package:daipetto/features/health/health_record_api.dart';
import 'package:daipetto/features/health/health_record_screen.dart';
import 'package:dio/dio.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const path = '/api/v1/pets/1/health-records';
const analysis = '/api/v1/analysis/pets/1';
const dependents = [path, '$analysis/weight', '$analysis/health-score'];

Map<String, dynamic> record(
  int id,
  String date, {
  double? weight,
  String? symptom,
  String? memo,
}) => {
  'healthRecordId': id,
  'recordedDate': date,
  'weight': weight,
  'symptom': symptom,
  'memo': memo,
};

Future<void> pump(
  WidgetTester tester,
  FakeAdapter adapter, {
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 640);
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
        home: const HealthRecordScreen(petId: 1),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

/// 記録の「⋮」を開いて選ぶ。
Future<void> menu(WidgetTester tester, String date, String item) async {
  await tap(tester, find.byTooltip('$dateの記録の操作'));
  await tap(tester, find.text(item));
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RequestOptions> writes = [];

/// 一覧は [records] を返し、書き込みは [write] に任せる。
FakeAdapter server(
  List<Map<String, dynamic>> records, {
  FutureOr<ResponseBody> Function()? write,
}) => FakeAdapter((request) {
  if (request.method == 'GET') {
    return switch (request.path) {
      '$analysis/weight' => ok({'points': <Object>[], 'summary': null}),
      '$analysis/health-score' => ok({
        'score': null,
        'grade': 'NO_DATA',
        'period': {'from': '2026-01-01', 'to': '2026-01-31'},
        'factors': <Object>[],
      }),
      _ => ok(records),
    };
  }
  writes.add(request);
  return write?.call() ?? ok();
});

final save = find.widgetWithText(FilledButton, '保存');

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
    tester.element(find.byType(HealthRecordScreen)),
  );
  container.listen(healthRecordsProvider(1), (_, _) {});
  container.listen(weightTrendProvider(1), (_, _) {});
  container.listen(healthScoreProvider(1), (_, _) {});
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => writes = []);

  testWidgets('新しい日付順に表示する', (tester) async {
    await pump(
      tester,
      server([
        record(1, '2026-01-01', weight: 4),
        record(2, '2026-02-01', symptom: '咳', memo: '様子見'),
        record(3, '2026-02-01', symptom: '元気'),
      ]),
    );

    // 同じ日は後から登録した記録が先
    expect(
      tester.getTopLeft(find.text('症状: 元気')).dy,
      lessThan(tester.getTopLeft(find.text('症状: 咳')).dy),
    );
    await tester.scrollUntilVisible(
      find.text('2026-01-01'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.getTopLeft(find.text('2026-02-01').last).dy,
      lessThan(tester.getTopLeft(find.text('2026-01-01')).dy),
    );
    expect(find.text('4.0\u00A0kg'), findsOneWidget);
    expect(find.text('症状: 咳'), findsOneWidget);
    expect(find.text('メモ: 様子見'), findsOneWidget);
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
    expect(find.textContaining('健康記録はまだありません。'), findsOneWidget);
  });

  testWidgets('登録は入力を検証し、全角の体重を送る', (tester) async {
    await pump(tester, server([]));
    await tap(tester, find.text('記録を追加'));

    await tap(tester, save);
    expect(find.text('体重・症状・メモのいずれかを入力してください。'), findsOneWidget);

    for (final bad in ['-1', '1000', '1.234']) {
      await tester.enterText(field('体重（任意）'), bad);
      await tap(tester, save);
      expect(find.textContaining('体重は0〜999.99'), findsOneWidget);
    }
    expect(writes, isEmpty);

    await tester.enterText(field('体重（任意）'), '４。５');
    await tap(tester, save);
    expect(writes.single.method, 'POST');
    expect(writes.single.path, path);
    expect(writes.single.data, {
      'recordedDate': formatDate(todayJst()),
      'weight': 4.5,
    });
    expect(find.text('記録を保存しました。'), findsOneWidget);
    expect(find.widgetWithText(AppBar, '健康記録'), findsOneWidget);
  });

  testWidgets('編集は空にした症状とメモを空文字で送り、体重は削除させない', (tester) async {
    await pump(
      tester,
      server([record(7, '2026-01-01', weight: 4.5, symptom: '咳', memo: 'm')]),
    );
    await menu(tester, '2026-01-01', '編集');

    await tester.enterText(field('体重（任意）'), '');
    await tap(tester, save);
    expect(find.textContaining('保存済みの体重は削除できません'), findsOneWidget);
    expect(writes, isEmpty);

    await tester.enterText(field('体重（任意）'), '5');
    await tester.enterText(field('症状（任意）'), '');
    await tester.enterText(field('メモ（任意）'), '');
    await tap(tester, save);
    expect(writes.single.method, 'PATCH');
    expect(writes.single.path, '/api/v1/health-records/7');
    expect(writes.single.data, {
      'recordedDate': '2026-01-01',
      'weight': 5.0,
      'symptom': '',
      'memo': '',
    });
  });

  testWidgets('二度押しは一度だけ送り、失敗しても入力を残す', (tester) async {
    final response = Completer<ResponseBody>();
    await pump(tester, server([], write: () => response.future));
    await tap(tester, find.text('記録を追加'));
    await tester.enterText(field('症状（任意）'), '咳');

    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.tap(save);
    await tester.pump(const Duration(milliseconds: 100));
    expect(writes, hasLength(1));

    response.complete(apiError(400, 'VALIDATION-001', '入力が不正です。'));
    await tester.pumpAndSettle();
    expect(find.text('入力が不正です。'), findsOneWidget);
    expect(find.text('咳'), findsOneWidget);

    // 変更があるので閉じる前に確認する
    await tap(tester, find.byType(CloseButton));
    expect(find.text('入力内容を破棄しますか？'), findsOneWidget);
    await tap(tester, find.text('破棄する'));
    expect(find.widgetWithText(AppBar, '健康記録'), findsOneWidget);
  });

  testWidgets('削除は確認してから送り、404でも一覧を取り直す', (tester) async {
    final adapter = server([
      record(7, '2026-01-01', weight: 4),
    ], write: () => apiError(404, 'HEALTH-001', '記録がありません。'));
    await pump(tester, adapter);

    await menu(tester, '2026-01-01', '削除');
    await tap(tester, find.text('キャンセル'));
    expect(writes, isEmpty);

    await menu(tester, '2026-01-01', '削除');
    await tap(tester, find.text('削除する'));
    expect(writes.single.method, 'DELETE');
    expect(find.text('記録がありません。'), findsOneWidget);
    expect(adapter.count(path), 2);
  });

  final writeActions = <String, Future<void> Function(WidgetTester)>{
    '登録': (tester) async {
      await tap(tester, find.text('記録を追加'));
      await tester.enterText(field('症状（任意）'), '咳');
      await tester.ensureVisible(save);
      await tester.tap(save);
    },
    '更新': (tester) async {
      await menu(tester, '2026-01-01', '編集');
      await tester.ensureVisible(save);
      await tester.tap(save);
    },
    '削除': (tester) async {
      await menu(tester, '2026-01-01', '削除');
      await tester.tap(find.text('削除する'));
    },
  };
  for (final MapEntry(key: name, value: start) in writeActions.entries) {
    for (final left in [false, true]) {
      testWidgets('$nameの後は関連データを取り直す（画面を離れた: $left）', (tester) async {
        final response = Completer<ResponseBody>();
        final adapter = server([
          record(7, '2026-01-01', weight: 4),
        ], write: () => response.future);
        await pump(tester, adapter);
        await watchDependents(tester);
        final before = [for (final p in dependents) adapter.count(p)];

        await start(tester);
        await tester.pump(const Duration(milliseconds: 500));
        expect(writes, hasLength(1));
        if (left) await leave(tester);
        response.complete(ok());
        await tester.pumpAndSettle();

        // 一覧のパスは登録の POST も数える
        final posted = name == '登録' ? 1 : 0;
        expect(
          [for (final p in dependents) adapter.count(p)],
          [before[0] + 1 + posted, before[1] + 1, before[2] + 1],
        );
      });
    }
  }

  testWidgets('削除中は戻れない', (tester) async {
    final response = Completer<ResponseBody>();
    await pump(
      tester,
      server([
        record(7, '2026-01-01', weight: 4),
      ], write: () => response.future),
    );
    final scope = find.descendant(
      of: find.byType(HealthRecordScreen),
      matching: find.byWidgetPredicate((w) => w is PopScope),
    );
    bool canPop() => (tester.widget(scope) as PopScope).canPop;
    expect(canPop(), isTrue);

    await menu(tester, '2026-01-01', '削除');
    await tester.tap(find.text('削除する'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(canPop(), isFalse);

    response.complete(ok());
    await tester.pumpAndSettle();
    expect(canPop(), isTrue);
  });

  testWidgets('文字サイズ2倍でもはみ出さない', (tester) async {
    await pump(
      tester,
      server([
        record(1, '2026-01-01', weight: 999.99, symptom: '咳' * 50, memo: 'め'),
      ]),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    await tap(tester, find.text('記録を追加'));
    await tap(tester, save);
    expect(tester.takeException(), isNull);
  });
}
