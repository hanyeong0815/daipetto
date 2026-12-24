import 'dart:async';

import 'package:daipetto/core/date/jst.dart';
import 'package:daipetto/features/analysis/analysis_api.dart';
import 'package:daipetto/features/home/home_screen.dart';
import 'package:dio/dio.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support.dart';

String day(int offset) => formatDate(todayJst().add(Duration(days: offset)));

Map<String, Object?> vaccination(int id, String name, int offset) => {
  'vaccinationId': id,
  'vaccineName': name,
  'scheduledDate': day(offset),
  'completedDate': null,
  'status': 'SCHEDULED',
};

final pets = [
  {'id': 1, 'name': 'モモ', 'petType': 'DOG', 'weight': 4.3},
  {'id': 2, 'name': 'ソラ', 'petType': 'CAT'},
];

Map<String, Object?> record(
  int id,
  String date, {
  double? weight,
  String? symptom,
}) => {
  'healthRecordId': id,
  'recordedDate': date,
  'weight': weight,
  'symptom': symptom,
};

FakeHandler server({List<Object?>? petList, bool Function()? fail}) =>
    (RequestOptions request) => switch (request.path) {
      '/api/v1/users/me' => me(),
      '/api/v1/pets' => ok(petList ?? pets),
      '/api/v1/pets/1/health-records' => ok([
        record(3, '2026-12-20', symptom: '咳'),
        record(2, '2026-12-10', weight: 4.5),
        record(1, '2026-12-01', weight: 4.3),
      ]),
      '/api/v1/pets/2/health-records' => apiError(500, 'SERVER-001', '記録エラー'),
      '/api/v1/pets/1/vaccinations' => ok([
        vaccination(1, '混合ワクチン', 3),
        vaccination(2, '狂犬病', -2),
      ]),
      '/api/v1/pets/2/vaccinations' =>
        (fail?.call() ?? false)
            ? apiError(500, 'SERVER-001', 'サーバーエラー')
            : ok([vaccination(3, '三種混合', 0)]),
      '/api/v1/notifications' => ok([
        {
          'notificationId': 1,
          'title': 't',
          'message': 'm',
          'isRead': false,
          'createdAt': '2026-05-20T10:00:00+09:00',
        },
      ]),
      _ => tokens(1),
    };

Future<FakeAdapter> pump(
  WidgetTester tester,
  FakeHandler handler, {
  double textScale = 1,
}) async {
  final adapter = FakeAdapter(handler);
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  Widget stub(BuildContext _, GoRouterState state) =>
      Scaffold(body: Text('stub:${state.uri.path}'));
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/:a', builder: stub),
      GoRoute(path: '/:a/:b', builder: stub),
      GoRoute(path: '/:a/:b/:c', builder: stub),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: fakeOverrides(adapter, MemoryTokenStore('refresh0')),
      child: MaterialApp.router(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return adapter;
}

Future<void> resume(WidgetTester tester) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// 復帰と更新で取り直すもの。
const refetched = [
  '/api/v1/pets',
  '/api/v1/pets/1/vaccinations',
  '/api/v1/pets/1/health-records',
  '/api/v1/notifications',
];

void main() {
  testWidgets('超過を先頭に接種予定を並べ、未読件数を出し、タップで移動する', (tester) async {
    await pump(tester, server());

    expect(find.text('こんにちは、たろうさん！'), findsOneWidget);
    expect(find.text('未読の通知 1件'), findsOneWidget);
    final overdue = tester.getTopLeft(find.text('2日超過')).dy;
    final today = tester.getTopLeft(find.text('今日')).dy;
    expect(overdue, lessThan(today));
    await reveal(tester, find.text('あと3日'));
  });

  testWidgets('接種予定をタップするとそのペットのワクチン画面へ移る', (tester) async {
    await pump(tester, server());

    await tester.tap(find.text('モモ：狂犬病'));
    await tester.pumpAndSettle();

    expect(find.text('stub:/pets/1/vaccinations'), findsOneWidget);
  });

  testWidgets('1匹の取得に失敗しても他は表示し、再試行できる', (tester) async {
    var failing = true;
    await pump(tester, server(fail: () => failing));

    expect(find.text('一部のワクチン接種予定を読み込めませんでした。'), findsOneWidget);
    expect(find.text('サーバーエラー'), findsOneWidget);
    expect(find.text('モモ：狂犬病'), findsOneWidget);

    failing = false;
    await tester.tap(find.widgetWithText(TextButton, '再試行').first);
    await tester.pumpAndSettle();

    expect(find.text('一部のワクチン接種予定を読み込めませんでした。'), findsNothing);
    expect(find.text('ソラ：三種混合'), findsOneWidget);
  });

  testWidgets('ペットが無ければ説明と登録の入口を出す', (tester) async {
    await pump(tester, server(petList: []));

    expect(find.textContaining('まとめて管理するアプリです'), findsOneWidget);
    await tester.tap(find.text('ペットを登録する'));
    await tester.pumpAndSettle();
    expect(find.text('stub:/pets/new'), findsOneWidget);
  });

  testWidgets('ペット一覧の取得失敗はサーバーの文言と再試行を出す', (tester) async {
    final ok = server();
    await pump(
      tester,
      (r) => r.path == '/api/v1/pets'
          ? apiError(500, 'SERVER-001', 'サーバーエラー')
          : ok(r),
    );

    expect(find.text('サーバーエラー'), findsOneWidget);
    expect(find.text('再試行'), findsOneWidget);
  });

  testWidgets('復帰したら再取得し、取得中も失敗しても表示を残す', (tester) async {
    Completer<ResponseBody>? pending;
    final handler = server();
    final adapter = await pump(
      tester,
      (r) => r.path == '/api/v1/pets' && pending != null
          ? pending.future
          : handler(r),
    );
    await reveal(tester, find.text('4.5\u00A0kg'));
    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    // 上に重ねて開いている分析の画面も、復帰したら取り直す
    ProviderScope.containerOf(tester.element(find.byType(ListView)))
        .listen(healthScoreProvider(1), (_, _) {});
    await tester.pumpAndSettle();
    const score = '/api/v1/analysis/pets/1/health-score';
    final scored = adapter.count(score);
    final before = [for (final p in refetched) adapter.count(p)];
    final dueText = tester.widget(find.text('今日'));

    pending = Completer();
    await resume(tester);
    expect(find.text('モモ：狂犬病'), findsOneWidget);
    // 取得を待たずに作り直すので、日付をまたいだ「あとN日」も新しくなる
    expect(tester.widget(find.text('今日')), isNot(same(dueText)));
    pending.complete(apiError(500, 'SERVER-001', '更新エラー'));
    await tester.pumpAndSettle();

    expect(find.text('更新エラー'), findsOneWidget);
    expect(find.text('モモ：狂犬病'), findsOneWidget);
    for (var i = 0; i < refetched.length; i++) {
      expect(adapter.count(refetched[i]), before[i] + 1, reason: refetched[i]);
    }
    expect(adapter.count(score), scored + 1);

    pending = null;
    await tester.tap(find.widgetWithText(TextButton, '再試行').first);
    await tester.pumpAndSettle();
    expect(find.text('更新エラー'), findsNothing);
  });

  testWidgets('自分の操作でしか変わらない画面なので、引っ張っても更新しない', (tester) async {
    final adapter = await pump(tester, server());
    await reveal(tester, find.text('4.5\u00A0kg'));
    await tester.drag(find.byType(ListView), const Offset(0, 1000));
    await tester.pumpAndSettle();
    final before = [for (final p in refetched) adapter.count(p)];

    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(find.byType(RefreshIndicator), findsNothing);
    for (var i = 0; i < refetched.length; i++) {
      expect(adapter.count(refetched[i]), before[i], reason: refetched[i]);
    }
  });

  testWidgets('同じ日の記録は応答の順序によらず、後から登録したものを最新とする', (tester) async {
    final handler = server();
    await pump(
      tester,
      (r) => r.path == '/api/v1/pets/1/health-records'
          ? ok([
              record(1, '2026-12-10', weight: 4.3, symptom: '咳'),
              record(2, '2026-12-10', weight: 4.5, symptom: '元気'),
            ])
          : handler(r),
    );

    await reveal(tester, find.text('4.5\u00A0kg'));
    expect(find.text('2026-12-10'), findsOneWidget);
    expect(find.text('前回より +0.2\u00A0kg'), findsOneWidget);
    expect(find.text('症状 元気（2026-12-10）'), findsOneWidget);
  });

  testWidgets('ペットごとの体重・前回差・症状を出し、失敗は個別に扱い、記録へ移る', (tester) async {
    await pump(tester, server());

    await reveal(tester, find.text('4.5\u00A0kg'));
    expect(find.text('2026-12-10'), findsOneWidget);
    expect(find.text('前回より +0.2\u00A0kg'), findsOneWidget);
    // ペットは1回だけ出る
    expect(find.text('モモ'), findsOneWidget);
    expect(find.text('症状 咳（2026-12-20）'), findsOneWidget);
    await reveal(tester, find.textContaining('記録エラー'));
    await reveal(tester, find.text('前回より +0.2\u00A0kg').hitTestable());
    await tester.tap(find.text('前回より +0.2\u00A0kg'));
    await tester.pumpAndSettle();
    expect(find.text('stub:/pets/1/health'), findsOneWidget);
  });

  testWidgets('全ペットを出し、健康の記録は3匹まで取得する', (tester) async {
    final adapter = await pump(
      tester,
      server(
        petList: [
          for (var i = 1; i <= 5; i++)
            {'id': i, 'name': 'p$i', 'petType': 'DOG'},
        ],
      ),
    );

    for (var i = 1; i <= 5; i++) {
      await reveal(tester, find.text('p$i'));
    }
    expect(
      [
        for (var i = 1; i <= 5; i++)
          adapter.count('/api/v1/pets/$i/health-records'),
      ],
      [1, 1, 1, 0, 0],
    );
  });

  testWidgets('文字サイズ2倍でもはみ出さない', (tester) async {
    await pump(tester, server(fail: () => true), textScale: 2);
    await reveal(tester, find.text('ソラ'));
    expect(tester.takeException(), isNull);
  });
}
