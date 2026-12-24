import 'dart:async';

import 'package:daipetto/core/router/app_shell.dart';
import 'package:daipetto/features/notifications/notification_api.dart';
import 'package:daipetto/features/notifications/notifications_screen.dart';
import 'package:dio/dio.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'support.dart';

Map<String, Object?> notification(int id, {bool read = false}) => {
  'notificationId': id,
  'title': '通知$id',
  'message': '本文$id',
  'isRead': read,
  'createdAt': '2026-05-20T01:00:00Z',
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
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NotificationsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const readPath = '/api/v1/notifications/1/read';

void main() {
  testWidgets('未読を文字で示し、JSTで時刻を出し、2回タップしても1回だけ既読にする', (tester) async {
    final response = Completer<ResponseBody>();
    var read = false;
    final adapter = FakeAdapter((RequestOptions r) {
      if (r.path == readPath) return response.future;
      return ok([notification(1, read: read), notification(2, read: true)]);
    });
    await pump(tester, adapter);

    expect(find.text('未読'), findsOneWidget);
    expect(find.text('2026-05-20 10:00'), findsNWidgets(2));

    await tester.tap(find.text('通知1'));
    await tester.tap(find.text('通知1'));
    await tester.tap(find.text('通知2'));
    read = true;
    response.complete(ok());
    await tester.pumpAndSettle();

    expect(adapter.count(readPath), 1);
    expect(adapter.count('/api/v1/notifications/2/read'), 0);
    expect(find.text('未読'), findsNothing);
  });

  testWidgets('既読に失敗しても一覧は残り、もう一度試せる', (tester) async {
    final adapter = FakeAdapter(
      (r) => r.path == readPath
          ? apiError(500, 'SERVER-001', '失敗しました')
          : ok([notification(1)]),
    );
    await pump(tester, adapter);

    await tester.tap(find.text('通知1'));
    await tester.pumpAndSettle();
    expect(find.text('失敗しました'), findsOneWidget);
    expect(find.text('未読'), findsOneWidget);

    await tester.tap(find.text('通知1'));
    await tester.pumpAndSettle();
    expect(adapter.count(readPath), 2);
  });

  testWidgets('すべて既読は4件ずつ1回だけ送り、失敗件数を知らせて取り直す', (tester) async {
    final gate = Completer<void>();
    var lists = 0;
    final adapter = FakeAdapter((RequestOptions r) async {
      if (!r.path.endsWith('/read')) {
        lists++;
        return ok([
          for (var i = 1; i <= 6; i++) notification(i),
          notification(7, read: true),
        ]);
      }
      await gate.future;
      return r.path == readPath ? apiError(500, 'SERVER-001', '失敗') : ok();
    });
    await pump(tester, adapter);
    int reads() =>
        adapter.requests.where((r) => r.path.endsWith('/read')).length;
    final before = lists;

    await tester.tap(find.byTooltip('すべて既読にする'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip('すべて既読にする'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(reads(), 4);

    gate.complete();
    await tester.pumpAndSettle();
    expect(reads(), 6);
    expect(find.text('1件を既読にできませんでした。失敗'), findsOneWidget);
    expect(lists, before + 1);
    // 失敗した1件だけが未読のまま
    expect(find.text('未読'), findsOneWidget);
  });

  testWidgets('すべて既読は通信できなければ最初の4件で止め、残りも未読のまま知らせる', (tester) async {
    var isOffline = true;
    final adapter = FakeAdapter((RequestOptions r) {
      if (r.path.endsWith('/read')) return isOffline ? offline(r) : ok();
      return ok([for (var i = 1; i <= 10; i++) notification(i)]);
    });
    await pump(tester, adapter);
    int reads() =>
        adapter.requests.where((r) => r.path.endsWith('/read')).length;

    await tester.tap(find.byTooltip('すべて既読にする'));
    await tester.pumpAndSettle();
    expect(reads(), 4);
    expect(find.textContaining('10件を既読にできませんでした。'), findsOneWidget);

    // 送らなかった分も含めて、もう一度試せる
    isOffline = false;
    await tester.tap(find.byTooltip('すべて既読にする'));
    await tester.pumpAndSettle();
    expect(reads(), 14);
    expect(find.text('未読'), findsNothing);
  });

  testWidgets('すべて既読の途中で画面が無くなったら、残りを送らない', (tester) async {
    final gate = Completer<void>();
    final adapter = FakeAdapter((RequestOptions r) async {
      if (!r.path.endsWith('/read')) {
        return ok([for (var i = 1; i <= 6; i++) notification(i)]);
      }
      await gate.future;
      return ok();
    });
    await pump(tester, adapter);
    int reads() =>
        adapter.requests.where((r) => r.path.endsWith('/read')).length;

    await tester.tap(find.byTooltip('すべて既読にする'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(reads(), 4);
    await tester.pumpWidget(const SizedBox());
    gate.complete();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(reads(), 4);
  });

  testWidgets('更新に失敗しても一覧を残し、帯から再試行できる', (tester) async {
    var fail = false;
    await pump(
      tester,
      FakeAdapter(
        (_) =>
            fail ? apiError(500, 'SERVER-001', '更新エラー') : ok([notification(1)]),
      ),
    );

    fail = true;
    await tester.fling(find.byType(ListView), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(find.text('更新エラー'), findsOneWidget);
    expect(find.text('通知1'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('再試行'));
    await tester.pumpAndSettle();
    expect(find.text('更新エラー'), findsNothing);
  });

  testWidgets('未読が無ければすべて既読は出さない', (tester) async {
    await pump(tester, FakeAdapter((_) => ok([notification(1, read: true)])));
    expect(find.byTooltip('すべて既読にする'), findsNothing);
  });

  testWidgets('通知タブを選ぶたびに取り直す', (tester) async {
    const listPath = '/api/v1/notifications';
    final adapter = FakeAdapter((_) => ok([notification(1)]));
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => AppShell(shell: shell),
          branches: [
            for (final (path, screen) in <(String, Widget)>[
              // ホームと同じく、通知を先に読み込んでいるタブ
              (
                '/home',
                Consumer(
                  builder: (_, ref, _) {
                    ref.watch(notificationsProvider);
                    return const SizedBox();
                  },
                ),
              ),
              ('/pets', const SizedBox()),
              ('/notifications', const NotificationsScreen()),
            ])
              StatefulShellBranch(
                routes: [GoRoute(path: path, builder: (_, _) => screen)],
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: fakeOverrides(adapter, MemoryTokenStore()),
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> select(IconData icon) async {
      await tester.tap(find.byIcon(icon));
      await tester.pumpAndSettle();
    }

    expect(adapter.count(listPath), 1);
    await select(Icons.notifications_outlined);
    expect(adapter.count(listPath), 2);
    await select(Icons.home_outlined);
    await select(Icons.notifications_outlined);
    expect(adapter.count(listPath), 3);
  });

  testWidgets('空とエラーの表示と再試行', (tester) async {
    var fail = true;
    await pump(
      tester,
      FakeAdapter((_) => fail ? apiError(500, 'SERVER-001', '取得に失敗') : ok([])),
    );
    expect(find.text('取得に失敗'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('再試行'));
    await tester.pumpAndSettle();
    expect(find.textContaining('通知はありません'), findsOneWidget);
  });

  testWidgets('文字サイズ2倍でもはみ出さない', (tester) async {
    await pump(
      tester,
      FakeAdapter((_) => ok([notification(1), notification(2)])),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
