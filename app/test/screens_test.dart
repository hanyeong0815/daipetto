import 'dart:async';

import 'package:daipetto/app.dart';
import 'package:daipetto/core/api/api_exception.dart';
import 'package:daipetto/core/theme/app_theme.dart';
import 'package:daipetto/core/widgets/async_state_view.dart';
import 'package:dio/dio.dart';
import 'package:daipetto/core/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Future<void> pumpApp(
  WidgetTester tester,
  FakeAdapter adapter, {
  String? refreshToken,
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
      overrides: fakeOverrides(adapter, MemoryTokenStore(refreshToken)),
      child: const DaipettoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 未確認として赤い枠になっている項目の数。
int redPanels(WidgetTester tester) => tester
    .widgetList<Container>(
      find.ancestor(
        of: find.byType(CheckboxListTile),
        matching: find.byType(Container),
      ),
    )
    .where(
      (c) => switch (c.foregroundDecoration) {
        BoxDecoration(:final Border border) =>
          border.top.color == buildTheme().colorScheme.error,
        _ => false,
      },
    )
    .length;

ResponseBody Function(RequestOptions) serverFor(String role) =>
    (request) => switch (request.path) {
      '/api/v1/users/me' => me(role: role),
      '/api/v1/users' => ok({'userId': 1}),
      _ => tokens(1),
    };

void main() {
  testWidgets('ログインするとホームと下部ナビを表示する', (tester) async {
    await pumpApp(tester, FakeAdapter(serverFor('ROLE_USER')));

    await tester.enterText(field('メールアドレス'), 'a@example.com');
    await tester.enterText(field('パスワード'), 'password');
    await tap(tester, find.widgetWithText(FilledButton, 'ログイン'));

    expect(find.byType(NavigationBar), findsOneWidget);
    for (final label in ['ホーム', 'ペット', '通知']) {
      expect(find.text(label), findsWidgets);
    }
    await tap(tester, find.byTooltip('アカウントメニュー'));
    expect(find.text('ログアウト'), findsOneWidget);
    expect(find.text('ユーザー管理'), findsNothing);

    await tap(tester, find.text('ログアウト'));
    await tap(tester, find.widgetWithText(FilledButton, 'ログアウト'));
    expect(field('メールアドレス'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('通知タブの未読件数は読み上げにも出し、取得を増やさない', (tester) async {
    final other = serverFor('ROLE_USER');
    final adapter = FakeAdapter(
      (r) => r.path == '/api/v1/notifications'
          ? ok([
              {
                'notificationId': 1,
                'title': 't',
                'message': 'm',
                'isRead': false,
                'createdAt': '2026-05-20T10:00:00+09:00',
              },
            ])
          : other(r),
    );
    await pumpApp(tester, adapter, refreshToken: 'refresh0');

    final tab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.bySemanticsLabel(RegExp('未読の通知 1件')),
    );
    expect(tab, findsOneWidget);
    await tap(tester, find.text('ペット').last);
    expect(adapter.count('/api/v1/notifications'), 1);

    // ログアウトの途中で画面が取り直そうとしても、Token なしの要求は送らない
    await tap(tester, find.text('ホーム').last);
    await tap(tester, find.byTooltip('アカウントメニュー'));
    await tap(tester, find.text('ログアウト'));
    await tap(tester, find.widgetWithText(FilledButton, 'ログアウト'));
    expect(find.byType(NavigationBar), findsNothing);
    expect(adapter.count('/api/v1/notifications'), 1);
    expect(adapter.count('/api/v1/pets'), 1);
  });

  testWidgets('ログアウトで消えていく画面に、エラーを出さない', (tester) async {
    await pumpApp(
      tester,
      FakeAdapter(serverFor('ROLE_USER')),
      refreshToken: 'refresh0',
    );
    await tap(tester, find.byTooltip('アカウントメニュー'));
    await tap(tester, find.text('ログアウト'));
    await tester.tap(find.widgetWithText(FilledButton, 'ログアウト'));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.textContaining('ログイン状態が変わりました'), findsNothing, reason: '$i');
    }
    expect(field('メールアドレス'), findsOneWidget);
  });

  testWidgets('韓国語では、画面とダイアログに韓国語の書体を先に使う', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('ko')];
    await pumpApp(
      tester,
      FakeAdapter(serverFor('ROLE_USER')),
      refreshToken: 'refresh0',
    );
    String? family(Finder f) =>
        Theme.of(tester.element(f)).textTheme.bodyMedium!.fontFamily;
    expect(family(find.byType(NavigationBar)), 'LINESeedKR');
    await tap(tester, find.byTooltip('계정 메뉴'));
    await tap(tester, find.text('로그아웃'));
    expect(family(find.byType(AlertDialog)), 'LINESeedKR');
  });

  testWidgets('システム管理者はユーザー管理を開いて戻れる', (tester) async {
    await pumpApp(
      tester,
      FakeAdapter(serverFor('ROLE_SYSTEM_ADMIN')),
      refreshToken: 'refresh0',
    );

    await tap(tester, find.byTooltip('アカウントメニュー'));
    await tap(tester, find.text('ユーザー管理'));
    expect(find.widgetWithText(AppBar, 'ユーザー管理'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('入力が足りなければ送信しない', (tester) async {
    final adapter = FakeAdapter(serverFor('ROLE_USER'));
    await pumpApp(tester, adapter);

    await tap(tester, find.widgetWithText(FilledButton, 'ログイン'));

    expect(find.text('メールアドレスを入力してください。'), findsOneWidget);
    expect(find.text('パスワードを入力してください。'), findsOneWidget);
    expect(adapter.requests, isEmpty);
  });

  testWidgets('利用停止はサーバーの文言を表示する', (tester) async {
    await pumpApp(
      tester,
      FakeAdapter((_) => apiError(403, 'AUTH-002', '利用停止中のアカウントです。')),
    );

    await tester.enterText(field('メールアドレス'), 'a@example.com');
    await tester.enterText(field('パスワード'), 'password');
    await tap(tester, find.widgetWithText(FilledButton, 'ログイン'));

    expect(find.text('利用停止中のアカウントです。'), findsOneWidget);
  });

  testWidgets('会員登録の検証・サーバーエラー・成功', (tester) async {
    var duplicate = true;
    final adapter = FakeAdapter(
      (_) => duplicate
          ? apiError(409, 'USER-001', '既に登録済みのメールアドレスです。')
          : ok({'userId': 1}),
    );
    await pumpApp(tester, adapter);
    await tap(tester, find.textContaining('会員登録'));

    await tester.enterText(field('メールアドレス'), 'a@example.com');
    await tester.enterText(field('パスワード'), 'password1');
    await tester.enterText(field('パスワード確認'), 'password2');
    await tester.enterText(field('ニックネーム'), 'たろう');
    final submit = find.widgetWithText(FilledButton, '会員登録を完了する');
    await tap(tester, submit);
    expect(find.text('パスワードが一致しません。'), findsOneWidget);
    // 入力欄の誤りと同時に、未確認の項目も示す
    expect(find.textContaining('チェックを入れてください'), findsOneWidget);
    expect(redPanels(tester), 3);
    await tap(tester, find.text('16歳以上です（必須）'));
    expect(redPanels(tester), 2);
    await tap(tester, find.text('16歳以上です（必須）'));

    await tester.enterText(field('パスワード確認'), 'password1');
    await tap(tester, submit);
    const required = '必須項目を確認して、チェックを入れてください。';
    expect(find.text(required), findsOneWidget);
    // 下までスクロールした位置で見えるよう、登録ボタンのすぐ上に出す
    expect(find.text(required).hitTestable(), findsOneWidget);
    expect(adapter.requests, isEmpty);

    // どれか1つでも外れていれば送信しない
    final boxes = [
      '16歳以上です（必須）',
      '利用規約への同意（必須）',
      'プライバシーポリシーを確認しました（\u2060必\u2060須\u2060）',
    ];
    for (final box in boxes) {
      await tap(tester, find.text(box));
    }
    for (final box in boxes) {
      await tap(tester, find.text(box));
      await tap(tester, submit);
      expect(find.text(required), findsOneWidget);
      expect(adapter.requests, isEmpty);
      await tap(tester, find.text(box));
    }
    await tap(tester, submit);
    expect(find.text('既に登録済みのメールアドレスです。'), findsOneWidget);

    duplicate = false;
    await tap(tester, submit);
    expect(find.widgetWithText(FilledButton, 'ログイン'), findsOneWidget);
    expect(adapter.requests.last.body, {
      'email': 'a@example.com',
      'password': 'password1',
      'nickname': 'たろう',
    });
  });

  testWidgets('規約の本文を開いて戻っても入力内容は残る', (tester) async {
    await pumpApp(tester, FakeAdapter((_) => ok()));
    await tap(tester, find.textContaining('会員登録'));
    await tester.enterText(field('メールアドレス'), 'a@example.com');
    await tester.enterText(field('パスワード'), 'password1');
    await tester.enterText(field('パスワード確認'), 'password2');
    await tester.enterText(field('ニックネーム'), 'たろう');
    await tap(tester, find.text('利用規約への同意（必須）'));

    for (final (link, heading) in [
      ('利用規約を読む', '第1条（適用）'),
      ('プライバシーポリシーを読む', '1. 利用目的と取得する情報'),
    ]) {
      await tap(tester, find.text(link));
      expect(find.text(heading), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      for (final text in ['a@example.com', 'password1', 'password2', 'たろう']) {
        expect(find.text(text), findsOneWidget);
      }
      expect(
        tester
            .widgetList<Checkbox>(find.byType(Checkbox))
            .where((box) => box.value ?? false),
        hasLength(1),
      );
    }
  });

  testWidgets('再取得に失敗してもデータを残し、帯から再試行できる', (tester) async {
    var fail = false;
    final gate = <Completer<String>>[];
    final provider = FutureProvider.autoDispose<String>((ref) {
      if (fail) throw const ApiException('取得に失敗しました。');
      if (gate.isNotEmpty) return gate.single.future;
      return 'データ';
    });
    late WidgetRef widgetRef;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                widgetRef = ref;
                return AsyncStateView(
                  value: ref.watch(provider),
                  onRefresh: () => ref.refresh(provider.future),
                  builder: (data) => ListView(children: [Text(data)]),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    fail = true;
    widgetRef.invalidate(provider);
    await tester.pumpAndSettle();
    expect(find.text('データ'), findsOneWidget);
    expect(find.text('取得に失敗しました。'), findsOneWidget);

    fail = false;
    gate.add(Completer<String>());
    await tester.tap(find.text('再試行'));
    await tester.pump();
    expect(find.text('データ'), findsOneWidget);
    // 結果が出るまで帯を残し、再試行は押せない
    final retry = find.widgetWithText(TextButton, '再試行');
    expect(tester.widget<TextButton>(retry).onPressed, isNull);
    expect(find.text('再試行しています…'), findsOneWidget);
    gate.single.complete('新しいデータ');
    await tester.pumpAndSettle();
    expect(find.text('新しいデータ'), findsOneWidget);
    expect(find.text('再試行'), findsNothing);
  });

  testWidgets('権限を失った・対象が無い場合は、表示中のデータを消す', (tester) async {
    for (final status in [403, 404]) {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AsyncStateView(
            value: AsyncError<String>(
              ApiException('表示できません。', status: status),
              StackTrace.empty,
              // ignore: invalid_use_of_internal_member
            ).copyWithPrevious(const AsyncData('データ')),
            onRefresh: () async => null,
            builder: (data) => ListView(children: [Text(data)]),
          ),
        ),
      );
      expect(find.text('データ'), findsNothing);
      expect(find.text('表示できません。'), findsOneWidget);
    }
  });

  test('403・404 の後は、読み込みが成功するまでデータを隠す', () {
    AsyncValue<String> failed(int? status) => AsyncError<String>(
      ApiException('失敗', status: status),
      StackTrace.empty,
      // ignore: invalid_use_of_internal_member
    ).copyWithPrevious(const AsyncData('データ'));

    expect(hidesData(failed(null), wasHidden: false), isFalse);
    expect(hidesData(failed(403), wasHidden: false), isTrue);
    expect(hidesData(failed(null), wasHidden: true), isTrue);
    expect(hidesData(failed(500), wasHidden: true), isTrue);
    expect(hidesData(const AsyncLoading(), wasHidden: true), isTrue);
    expect(hidesData(const AsyncData('新'), wasHidden: true), isFalse);
  });

  Future<FakeAdapter> openWithdrawal(
    WidgetTester tester,
    FakeHandler withdrawal, {
    String role = 'ROLE_USER',
    double textScale = 1,
  }) async {
    final adapter = FakeAdapter(
      (request) => request.path == '/api/v1/users/me/withdrawal'
          ? withdrawal(request)
          : serverFor(role)(request),
    );
    await pumpApp(
      tester,
      adapter,
      refreshToken: 'refresh0',
      textScale: textScale,
    );
    await tap(tester, find.byTooltip('アカウントメニュー'));
    await tap(tester, find.text('設定'));
    await tester.scrollUntilVisible(find.text('退会'), 100);
    await tap(tester, find.text('退会'));
    return adapter;
  }

  final submit = find.widgetWithText(FilledButton, '退会する');
  final confirm = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(FilledButton, '退会する'),
  );

  testWidgets('設定にアカウントを表示し、規約を開いて戻れる', (tester) async {
    await pumpApp(
      tester,
      FakeAdapter(serverFor('ROLE_USER')),
      refreshToken: 'refresh0',
    );
    await tap(tester, find.byTooltip('アカウントメニュー'));
    await tap(tester, find.text('設定'));
    expect(find.text('a@example.com'), findsOneWidget);
    expect(find.text('たろう'), findsOneWidget);

    for (final (link, heading) in [
      ('利用規約', '第1条（適用）'),
      ('プライバシーポリシー', '1. 利用目的と取得する情報'),
    ]) {
      await tap(tester, find.text(link));
      expect(find.text(heading), findsOneWidget);
      await tap(tester, find.byType(BackButton));
      expect(find.text('a@example.com'), findsOneWidget);
    }
  });

  testWidgets('退会は確認してから1回だけ送り、ログイン画面で完了を知らせる', (tester) async {
    final gate = Completer<ResponseBody>();
    final adapter = await openWithdrawal(tester, (_) => gate.future);
    int sent() => adapter.count('/api/v1/users/me/withdrawal');

    await tap(tester, submit);
    expect(find.text('パスワードを入力してください。'), findsOneWidget);

    await tester.enterText(field('パスワード'), 'password1');
    await tap(tester, submit);
    await tap(tester, find.text('キャンセル'));
    expect(sent(), 0);

    await tap(tester, submit);
    await tester.tap(confirm);
    // 送信中は進行表示が続くので pumpAndSettle は使わない
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(
      find.ancestor(
        of: find.byType(CircularProgressIndicator),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(sent(), 1);

    gate.complete(ok());
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'ログイン'), findsOneWidget);
    expect(find.text('退会が完了しました。ご利用ありがとうございました。'), findsOneWidget);
    expect(adapter.count('/api/v1/auth/logout'), 0);
  });

  testWidgets('退会の失敗は理由を示し、ログインを保つ', (tester) async {
    late FakeHandler response;
    await openWithdrawal(tester, (request) => response(request));
    await tester.enterText(field('パスワード'), 'password1');

    for (final (handler, message) in <(FakeHandler, String)>[
      ((_) => apiError(400, 'USER-006', 'パスワードが違います。'), 'パスワードが違います。'),
      ((_) => apiError(429, 'AUTH-007', '試行回数が多すぎます。'), '試行回数が多すぎます。'),
      (offline, '退会できたか確認できませんでした'),
    ]) {
      response = handler;
      await tap(tester, submit);
      await tap(tester, confirm);
      expect(find.textContaining(message), findsOneWidget);
      expect(find.widgetWithText(AppBar, '退会'), findsOneWidget);
    }
  });

  testWidgets('システム管理者には退会できない理由を出し、入力欄を出さない', (tester) async {
    await openWithdrawal(tester, (_) => ok(), role: 'ROLE_SYSTEM_ADMIN');

    expect(find.textContaining('システム管理者は退会できません'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    expect(submit, findsNothing);
  });

  testWidgets('設定と退会は文字サイズ2倍でもはみ出さない', (tester) async {
    await openWithdrawal(tester, (_) => ok(), textScale: 2);
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('通信できないときは再試行画面を出す', (tester) async {
    await pumpApp(tester, FakeAdapter(offline), refreshToken: 'refresh0');

    expect(find.widgetWithText(FilledButton, '再試行'), findsOneWidget);
  });

  testWidgets('文字サイズ2倍でもはみ出さない', (tester) async {
    await pumpApp(tester, FakeAdapter(serverFor('ROLE_USER')), textScale: 2);
    expect(tester.takeException(), isNull);
    await tap(tester, find.textContaining('会員登録'));
    expect(tester.takeException(), isNull);
  });
}
