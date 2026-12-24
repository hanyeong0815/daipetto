import 'dart:async';

import 'package:daipetto/features/admin/admin_user_screen.dart';
import 'package:dio/dio.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const listPath = '/api/v1/admin/users';
const suspendPath = '/api/v1/admin/users/2/suspend';

Map<String, Object?> user(int id, String name) => {
  'userId': id,
  'email': 'u$id@example.com',
  'nickname': name,
  'role': 'ROLE_USER',
  'status': 'ACTIVE',
  'createdAt': '2026-10-01T12:00:00+09:00',
};

ResponseBody page(List<Object?> users, {int totalPages = 1}) => ok({
  'content': users,
  'totalElements': users.length,
  'totalPages': totalPages,
});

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
      overrides: fakeOverrides(adapter, MemoryTokenStore('refresh0')),
      child: const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AdminUserScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

FakeHandler server(FakeHandler list) =>
    (r) => switch (r.path) {
      '/api/v1/users/me' => me(role: 'ROLE_SYSTEM_ADMIN'),
      '/api/v1/auth/refresh' => tokens(1),
      _ => list(r),
    };

Future<void> settleTap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('自分には操作を出さず、停止は対象を示して確認してから1回送る', (tester) async {
    final response = Completer<ResponseBody>();
    final adapter = FakeAdapter(
      server(
        (r) => r.path == suspendPath
            ? response.future
            : page([user(1, '管理者'), user(2, 'はなこ')]),
      ),
    );
    await pump(tester, adapter);

    expect(find.text('管理者（自分）'), findsOneWidget);
    expect(find.byTooltip('管理者の操作'), findsNothing);

    await settleTap(tester, find.byTooltip('はなこの操作'));
    await settleTap(tester, find.text('アカウントを停止'));
    expect(find.text('対象：はなこ（u2@example.com）'), findsOneWidget);
    expect(adapter.count(suspendPath), 0);
    await tester.tap(find.text('停止する'));
    await tester.pump(const Duration(seconds: 1));

    // 処理中は操作できない
    expect(find.byTooltip('はなこの操作'), findsNothing);
    final lists = adapter.count(listPath);
    response.complete(ok());
    await tester.pumpAndSettle();

    expect(adapter.count(suspendPath), 1);
    expect(adapter.count(listPath), lists + 1);
    expect(find.text('アカウントを停止しました。'), findsOneWidget);
  });

  testWidgets('権限変更の本文を送り、失敗はサーバーの文言を出す', (tester) async {
    final adapter = FakeAdapter(
      server(
        (r) => r.path.endsWith('/role')
            ? apiError(404, 'USER-003', 'ユーザーが存在しません。')
            : page([user(2, 'はなこ')]),
      ),
    );
    await pump(tester, adapter);

    await settleTap(tester, find.byTooltip('はなこの操作'));
    await settleTap(tester, find.text('システム管理者に変更'));
    await settleTap(tester, find.text('変更する'));

    final sent = adapter.requests.singleWhere((r) => r.path.endsWith('/role'));
    expect(sent.body, {'role': 'ROLE_SYSTEM_ADMIN'});
    expect(find.text('ユーザーが存在しません。'), findsOneWidget);
  });

  testWidgets('検索と絞り込みは先頭ページから取り直す', (tester) async {
    final queries = <Map<String, dynamic>>[];
    await pump(
      tester,
      FakeAdapter(
        server((r) {
          queries.add(r.queryParameters);
          return page([user(2, 'はなこ')], totalPages: 3);
        }),
      ),
    );
    await settleTap(tester, find.text('次へ'));
    expect(queries.last['page'], 1);

    await tester.enterText(find.byType(TextField), ' hana ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(queries.last, {'keyword': 'hana', 'page': 0, 'size': 20});

    await settleTap(tester, find.text('次へ'));
    // F-07: 検索キーを押していない入力も絞り込みと一緒に適用する
    await tester.enterText(find.byType(TextField), 'taro');
    await settleTap(tester, find.byTooltip('絞り込み'));
    await settleTap(tester, find.text('停止中'));
    await settleTap(tester, find.text('閉じる'));
    expect(queries.last, {
      'keyword': 'taro',
      'status': 'SUSPENDED',
      'page': 0,
      'size': 20,
    });
  });

  testWidgets('最後のページが空になったら有効なページへ戻る', (tester) async {
    var removed = false;
    await pump(
      tester,
      FakeAdapter(
        server((r) {
          if (r.path == suspendPath) {
            removed = true;
            return ok();
          }
          if (r.queryParameters['page'] == 0) {
            return page([user(3, 'じろう')], totalPages: removed ? 1 : 2);
          }
          return page(
            removed ? [] : [user(2, 'はなこ')],
            totalPages: removed ? 1 : 2,
          );
        }),
      ),
    );
    await settleTap(tester, find.text('次へ'));
    await settleTap(tester, find.byTooltip('はなこの操作'));
    await settleTap(tester, find.text('アカウントを停止'));
    await settleTap(tester, find.text('停止する'));

    expect(find.text('じろう'), findsOneWidget);
    expect(find.text('該当するユーザーはいません。'), findsNothing);
  });

  testWidgets('古い検索の遅い応答は新しい結果を置き換えない', (tester) async {
    final slow = Completer<ResponseBody>();
    await pump(
      tester,
      FakeAdapter(
        server(
          (r) => switch (r.queryParameters['keyword']) {
            'old' => slow.future,
            'new' => page([user(2, '新しい')]),
            _ => page([]),
          },
        ),
      ),
    );
    Future<void> search(String keyword) async {
      await tester.enterText(find.byType(TextField), keyword);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump(const Duration(milliseconds: 100));
    }

    await search('old');
    await search('new');
    await tester.pumpAndSettle();
    slow.complete(page([user(3, '古い')]));
    await tester.pumpAndSettle();

    expect(find.text('新しい'), findsOneWidget);
    expect(find.text('古い'), findsNothing);
  });

  testWidgets('低い画面では検索欄も一覧と一緒にスクロールする', (tester) async {
    await pump(
      tester,
      FakeAdapter(
        server((_) => page([for (var i = 2; i < 8; i++) user(i, 'u$i')])),
      ),
    );
    tester.view.physicalSize = const Size(640, 360);
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.byType(TextField)).dy;

    await tester.drag(find.text('該当 6名'), const Offset(0, -60));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.byType(TextField)).dy, lessThan(before));
    expect(tester.takeException(), isNull);
  });

  testWidgets('更新に失敗しても一覧を残し、スクロール中も見える帯から再試行できる', (tester) async {
    var fail = false;
    Completer<ResponseBody>? pending;
    ResponseBody users() => page([for (var i = 2; i < 12; i++) user(i, 'u$i')]);
    await pump(
      tester,
      FakeAdapter(
        server(
          (_) =>
              pending?.future ??
              (fail ? apiError(500, 'SERVER-001', '更新エラー') : users()),
        ),
      ),
    );

    fail = true;
    await tester.fling(find.text('該当 10名'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(find.text('更新エラー'), findsOneWidget);
    expect(find.text('u2'), findsOneWidget);

    await tester.drag(find.text('該当 10名'), const Offset(0, -500));
    await tester.pumpAndSettle();
    final retry = find.widgetWithText(TextButton, '再試行');
    pending = Completer();
    await tester.tap(retry);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<TextButton>(retry).onPressed, isNull);

    pending.complete(users());
    await tester.pumpAndSettle();
    expect(retry, findsNothing);
    expect(find.textContaining('該当'), findsNothing, reason: '位置を保つ');
  });

  testWidgets('利用中に権限を失ったら、ほかのユーザーの一覧を消す', (tester) async {
    var denied = false;
    await pump(
      tester,
      FakeAdapter(
        server(
          (_) => denied
              ? apiError(403, 'AUTH-005', 'アクセス権限がありません。')
              : page([user(2, 'はなこ')]),
        ),
      ),
    );
    expect(find.text('はなこ'), findsOneWidget);

    denied = true;
    await tester.fling(find.text('該当 1名'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(find.text('アクセス権限がありません。'), findsOneWidget);
    expect(find.text('はなこ'), findsNothing);
    expect(find.textContaining('該当'), findsNothing);
  });

  testWidgets('権限を失った後は、再試行が通信エラーでも一覧を戻さない', (tester) async {
    var mode = 0;
    await pump(
      tester,
      FakeAdapter(
        server(
          (r) => switch (mode) {
            0 => page([user(2, 'hanako')]),
            1 => apiError(403, 'AUTH-005', 'denied'),
            _ => offline(r),
          },
        ),
      ),
    );
    mode = 1;
    await tester.fling(find.textContaining('該当'), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(find.text('hanako'), findsNothing);
    mode = 2;
    await settleTap(tester, find.text('再試行'));
    expect(find.text('hanako'), findsNothing, reason: 'after offline retry');
  });
  testWidgets('操作が権限エラーになったら一覧を消す', (tester) async {
    var denied = false;
    await pump(
      tester,
      FakeAdapter(
        server(
          (r) => denied
              ? apiError(403, 'AUTH-005', 'denied')
              : page([user(2, 'hanako')]),
        ),
      ),
    );
    denied = true;
    await settleTap(tester, find.byTooltip('hanakoの操作'));
    await settleTap(tester, find.text('アカウントを停止'));
    await settleTap(tester, find.text('停止する'));
    expect(find.text('denied'), findsWidgets);
    expect(find.text('hanako'), findsNothing, reason: 'after denied action');
  });

  testWidgets('空・エラーの表示と、文字サイズ2倍でもはみ出さない', (tester) async {
    var fail = true;
    await pump(
      tester,
      FakeAdapter(
        server(
          (_) => fail
              ? apiError(500, 'SERVER-001', '取得に失敗')
              : page([user(2, 'はなこ')], totalPages: 3),
        ),
      ),
      textScale: 2,
    );
    expect(find.text('取得に失敗'), findsOneWidget);

    fail = false;
    await tester.ensureVisible(find.text('再試行'));
    await settleTap(tester, find.text('再試行'));
    expect(find.text('はなこ'), findsOneWidget);
    await settleTap(tester, find.byTooltip('絞り込み'));
    expect(tester.takeException(), isNull);
  });
}
