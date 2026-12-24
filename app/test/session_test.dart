import 'dart:async';

import 'package:daipetto/core/api/api_exception.dart';
import 'package:daipetto/core/session/session.dart';
import 'package:daipetto/core/session/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const refreshPath = '/api/v1/auth/refresh';
const mePath = '/api/v1/users/me';
const loginPath = '/api/v1/auth/login';
const logoutPath = '/api/v1/auth/logout';
const withdrawalPath = '/api/v1/users/me/withdrawal';

/// 起動時に refresh1/access1 を受け取る。以降、access1 は期限切れとして 401 を返す。
class Server {
  Server({this.onRefresh});

  /// 2回目以降の再発行の応答。
  FutureOr<ResponseBody> Function(RequestOptions)? onRefresh;
  int refreshCount = 0;
  bool expired = false;

  late final adapter = FakeAdapter((request) {
    switch (request.path) {
      case refreshPath:
        refreshCount++;
        if (refreshCount == 1) return tokens(1);
        return onRefresh?.call(request) ?? tokens(refreshCount);
      case mePath:
        return me();
      case '/api/v1/auth/login':
        return tokens(9);
      case '/api/v1/auth/logout':
        return ok();
      default:
        if (expired && request.headers['Authorization'] == 'Bearer access1') {
          return apiError(401, 'AUTH-001', '認証に失敗しました。');
        }
        return ok(request.path);
    }
  });
}

Future<(ProviderContainer, MemoryTokenStore)> signedIn(Server server) async {
  final store = MemoryTokenStore('refresh0');
  final container = await startSession(server.adapter, store);
  expect(container.read(sessionProvider).status, SessionStatus.signedIn);
  server.expired = true;
  return (container, store);
}

Future<List<Object?>> callThree(ProviderContainer container) {
  final client = container.read(apiClientProvider);
  return Future.wait([
    for (final path in ['/a', '/b', '/c'])
      client.get<Object?>(path, (data) => data).catchError((Object e) => e),
  ]);
}

void main() {
  test('再発行が回数制限（429）になってもTokenを残す', () async {
    final store = MemoryTokenStore('refresh0');
    final container = await startSession(
      FakeAdapter((_) => apiError(429, 'AUTH-007', '試行回数が多すぎます。')),
      store,
    );

    expect(container.read(sessionProvider).status, SessionStatus.offline);
    expect(store.value, 'refresh0');
  });

  test('ログイン中の再発行が回数制限（429）になってもログアウトしない', () async {
    var limited = false;
    final store = MemoryTokenStore('refresh0');
    final container = await startSession(
      FakeAdapter((request) {
        if (limited && request.path == refreshPath) {
          return apiError(429, 'AUTH-007', '試行回数が多すぎます。');
        }
        if (limited) return apiError(401, 'AUTH-001', '認証に失敗しました。');
        return request.path == mePath ? me() : tokens(1);
      }),
      store,
    );
    limited = true;

    await callThree(container);

    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
    expect(store.value, 'refresh1');
  });

  group('退会', () {
    Future<(ProviderContainer, MemoryTokenStore, FakeAdapter)> start(
      FakeHandler withdrawal,
    ) async {
      final adapter = FakeAdapter(
        (request) => switch (request.path) {
          withdrawalPath => withdrawal(request),
          mePath => me(),
          _ => tokens(1),
        },
      );
      final store = MemoryTokenStore('refresh0');
      final container = await startSession(adapter, store);
      return (container, store, adapter);
    }

    Future<void> withdraw(ProviderContainer container) =>
        container.read(sessionProvider.notifier).withdraw('password1');

    test('成功したらログアウトAPIを呼ばずにトークンを破棄する', () async {
      final (container, store, adapter) = await start((_) => ok());

      await withdraw(container);

      final state = container.read(sessionProvider);
      expect(state.status, SessionStatus.signedOut);
      expect(state.message(ja), ja.withdrawalDone);
      expect(store.value, isNull);
      expect(adapter.count(logoutPath), 0);
      expect(adapter.requests.last.body, {'password': 'password1'});
    });

    for (final (status, code) in [
      (400, 'USER-006'),
      (409, 'USER-007'),
      (429, 'AUTH-007'),
    ]) {
      test('$code はログイン状態を保つ', () async {
        final (container, store, adapter) = await start(
          (_) => apiError(status, code, '理由'),
        );

        await expectLater(
          withdraw(container),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', code)),
        );

        expect(container.read(sessionProvider).status, SessionStatus.signedIn);
        expect(store.value, 'refresh1');
        expect(adapter.count(refreshPath), 1);
      });
    }

    test('401は再発行して1回だけ再送し、成功する', () async {
      var sent = 0;
      final (container, store, adapter) = await start(
        (_) => ++sent == 1 ? apiError(401, 'AUTH-001', '認証に失敗しました。') : ok(),
      );

      await withdraw(container);

      expect(adapter.count(withdrawalPath), 2);
      expect(adapter.count(refreshPath), 2);
      expect(container.read(sessionProvider).message(ja), ja.withdrawalDone);
      expect(store.value, isNull);
    });

    test('401の後の再発行が拒否されたら、セッションを破棄する', () async {
      var refreshed = 0;
      final adapter = FakeAdapter(
        (request) => switch (request.path) {
          withdrawalPath => apiError(401, 'AUTH-001', '認証に失敗しました。'),
          mePath => me(),
          _ =>
            ++refreshed == 1
                ? tokens(1)
                : apiError(401, 'AUTH-003', '無効なRefresh Tokenです。'),
        },
      );
      final store = MemoryTokenStore('refresh0');
      final container = await startSession(adapter, store);

      await expectLater(withdraw(container), throwsA(isA<ApiException>()));

      expect(adapter.count(withdrawalPath), 1);
      expect(container.read(sessionProvider).status, SessionStatus.signedOut);
      expect(store.value, isNull);
    });

    test('実行中にログアウトしたら、遅れた成功で状態を書き換えない', () async {
      final gate = Completer<ResponseBody>();
      final (container, _, _) = await start((_) => gate.future);

      final result = withdraw(container);
      final failed = expectLater(result, throwsA(isA<ApiException>()));
      await settle();
      await container.read(sessionProvider.notifier).logout();
      gate.complete(ok());

      await failed;
      expect(container.read(sessionProvider).message(ja), isNull);
    });
  });

  test('起動時の復元で再発行は1回だけで、新しいトークンを保存する', () async {
    final server = Server();
    final (container, store) = await signedIn(server);

    expect(server.adapter.count(refreshPath), 1);
    expect(store.value, 'refresh1');
    expect(server.adapter.requests.last.auth, 'Bearer access1');
    expect(container.read(sessionProvider).user?.nickname, 'たろう');
  });

  test('保存済みトークンが無ければ通信せずにログアウト状態', () async {
    final server = Server();
    final container = await startSession(server.adapter, MemoryTokenStore());

    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(server.adapter.requests, isEmpty);
  });

  test('起動時に通信できなければトークンを残して再試行できる', () async {
    var down = true;
    final adapter = FakeAdapter((request) {
      if (down) offline(request);
      return request.path == mePath ? me() : tokens(1);
    });
    final store = MemoryTokenStore('refresh0');
    final container = await startSession(adapter, store);

    expect(container.read(sessionProvider).status, SessionStatus.offline);
    expect(store.value, 'refresh0');

    down = false;
    await container.read(sessionProvider.notifier).retry();
    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
    expect(store.value, 'refresh1');
  });

  test('起動時に拒否されたらトークンを破棄する', () async {
    final adapter = FakeAdapter(
      (_) => apiError(401, 'AUTH-004', '期限切れのRefresh Tokenです。'),
    );
    final store = MemoryTokenStore('refresh0');
    final container = await startSession(adapter, store);

    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(store.value, isNull);
    expect(adapter.requests, hasLength(1));
  });

  test('同時の401は再発行1回で、すべて新しいトークンで成功する', () async {
    final gate = Completer<ResponseBody>();
    final server = Server(onRefresh: (_) => gate.future);
    final (container, store) = await signedIn(server);

    final results = callThree(container);
    await settle();
    gate.complete(tokens(2));

    expect(await results, ['/a', '/b', '/c']);
    expect(server.refreshCount, 2);
    expect(store.value, 'refresh2');
    final body = server.adapter.requests
        .lastWhere((r) => r.path == refreshPath)
        .body;
    expect(body, {'refreshToken': 'refresh1'});
  });

  test('再発行が拒否されたら全要求が失敗し、セッションを破棄する', () async {
    final gate = Completer<ResponseBody>();
    final server = Server(onRefresh: (_) => gate.future);
    final (container, store) = await signedIn(server);

    final results = callThree(container);
    await settle();
    gate.complete(apiError(401, 'AUTH-003', '無効なRefresh Tokenです。'));

    expect(await results, everyElement(isA<ApiException>()));
    expect(server.refreshCount, 2);
    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(store.value, isNull);
  });

  test('再発行が通信失敗なら全要求が失敗し、トークンは残す', () async {
    final server = Server(onRefresh: offline);
    final (container, store) = await signedIn(server);

    final results = await callThree(container);

    expect(results, everyElement(isA<ApiException>()));
    expect((results.first as ApiException).message(ja), contains('接続できません'));
    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
    expect(store.value, 'refresh1');
  });

  test('再送しても401なら繰り返さない', () async {
    final server = Server();
    final (container, _) = await signedIn(server);
    final original = server.adapter.handler;
    server.adapter.handler = (request) => request.path == '/a'
        ? apiError(401, 'AUTH-001', '認証に失敗しました。')
        : original(request);

    await expectLater(
      container.read(apiClientProvider).get('/a', (d) => d),
      throwsA(isA<ApiException>()),
    );
    expect(server.adapter.count('/a'), 2);
    expect(server.refreshCount, 2);
  });

  test('ログアウト後に返った再発行の応答は反映しない', () async {
    final gate = Completer<ResponseBody>();
    final server = Server(onRefresh: (_) => gate.future);
    final (container, store) = await signedIn(server);

    final results = callThree(container);
    await settle();
    await container.read(sessionProvider.notifier).logout();
    gate.complete(tokens(2));

    expect(await results, everyElement(isA<ApiException>()));
    await settle();
    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(store.value, isNull);
    expect(server.adapter.count('/a'), 1);
    // 実行中だった再発行の新しいトークンで失効させる
    expect(server.adapter.requests.last.path, logoutPath);
    expect(server.adapter.requests.last.auth, 'Bearer access2');
  });

  test('古いログインの応答は後のログアウトを打ち消さない', () async {
    final gate = Completer<ResponseBody>();
    final adapter = FakeAdapter((_) => gate.future);
    final store = MemoryTokenStore();
    final container = await startSession(adapter, store);
    final session = container.read(sessionProvider.notifier);

    final login = session.login('a@example.com', 'password');
    await session.logout();
    gate.complete(tokens(1));
    await login;

    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(store.value, isNull);
  });

  test('世代が変わると古いクライアントの要求は送られない', () async {
    final server = Server();
    final (container, _) = await signedIn(server);
    final old = container.read(apiClientProvider);

    await container.read(sessionProvider.notifier).logout();
    await container
        .read(sessionProvider.notifier)
        .login('b@example.com', 'password');

    expect(container.read(apiClientProvider), isNot(same(old)));
    await expectLater(old.get('/a', (d) => d), throwsA(isA<ApiException>()));
    expect(server.adapter.count('/a'), 0);
  });

  test('ログアウト後は Token なしの要求を送らないが、会員登録はできる', () async {
    final server = Server();
    final (container, _) = await signedIn(server);
    await container.read(sessionProvider.notifier).logout();
    await settle();

    final client = container.read(apiClientProvider);
    var answered = false;
    unawaited(client.get('/a', (d) => d).whenComplete(() => answered = true));
    await settle();
    expect(server.adapter.count('/a'), 0);
    expect(answered, isFalse);
    await client.post('/api/v1/users', (_) {});
    expect(server.adapter.count('/api/v1/users'), 1);
  });

  test('Access Token が期限切れのログアウトは1回だけ再発行して失効させ、保存しない', () async {
    final server = Server();
    final (container, store) = await signedIn(server);
    final original = server.adapter.handler;
    server.adapter.handler = (request) =>
        request.path == logoutPath &&
            request.headers['Authorization'] == 'Bearer access1'
        ? apiError(401, 'AUTH-001', '認証に失敗しました。')
        : original(request);

    await container.read(sessionProvider.notifier).logout();
    await settle();

    expect(server.refreshCount, 2);
    expect(server.adapter.requests.last.path, logoutPath);
    expect(server.adapter.requests.last.auth, 'Bearer access2');
    expect(store.value, isNull);
    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
  });

  test('通信不可の画面からのログアウトも再発行して失効させる', () async {
    var down = true;
    final adapter = FakeAdapter((request) {
      if (down) offline(request);
      return request.path == refreshPath ? tokens(1) : ok();
    });
    final store = MemoryTokenStore('refresh0');
    final container = await startSession(adapter, store);
    down = false;

    await container.read(sessionProvider.notifier).logout();
    await settle();

    expect(adapter.requests.last.path, logoutPath);
    expect(adapter.requests.last.auth, 'Bearer access1');
    expect(store.value, isNull);
  });

  test('サーバーの応答を待たずに端末のトークンを消してログアウト状態にする', () async {
    final gate = Completer<ResponseBody>();
    final server = Server();
    final (container, store) = await signedIn(server);
    final original = server.adapter.handler;
    server.adapter.handler = (request) =>
        request.path == logoutPath ? gate.future : original(request);

    await container.read(sessionProvider.notifier).logout();

    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(store.value, isNull);
    gate.complete(ok());
  });

  test('直後のログインはサーバーのログアウトを待ってから送る', () async {
    final gate = Completer<ResponseBody>();
    final server = Server();
    final (container, _) = await signedIn(server);
    final original = server.adapter.handler;
    server.adapter.handler = (request) =>
        request.path == logoutPath ? gate.future : original(request);
    final session = container.read(sessionProvider.notifier);
    await session.logout();

    final login = session.login('a@example.com', 'password');
    await settle();
    expect(server.adapter.count(loginPath), 0);
    gate.complete(ok());
    await login;

    expect(server.adapter.count(loginPath), 1);
    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
  });

  test('待ち時間を超えたログアウトは、ログイン後に何も送らない', () async {
    final gate = Completer<ResponseBody>();
    final server = Server(onRefresh: (_) => gate.future);
    final (container, store) = await signedIn(server);
    final session = container.read(sessionProvider.notifier)
      ..logoutWait = const Duration(milliseconds: 30);
    final results = callThree(container);
    // 再発行が始まる前にログアウトすると、待たずに送るのが正しい動作になる
    while (server.refreshCount < 2) {
      await settle();
    }
    await session.logout();

    await session.login('a@example.com', 'password');
    gate.complete(tokens(2));
    await results;
    await settle();

    expect(server.adapter.count(logoutPath), 0);
    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
    expect(store.value, 'refresh9');

    // 時間切れの後のログアウトも、サーバーに届く
    await session.logout();
    await settle();
    expect(server.adapter.requests.last.path, logoutPath);
    expect(server.adapter.requests.last.auth, 'Bearer access9');
  });

  test('古いセッションの拒否された再発行は新しいログインを終了させない', () async {
    final gate = Completer<ResponseBody>();
    final server = Server(onRefresh: (_) => gate.future);
    final (container, store) = await signedIn(server);
    final session = container.read(sessionProvider.notifier);
    final results = callThree(container);
    await settle();
    await session.login('b@example.com', 'password');

    gate.complete(apiError(401, 'AUTH-003', '無効なRefresh Tokenです。'));
    await results;

    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
    expect(store.value, 'refresh9');
  });

  test('再発行の後に届いた401は再発行せず、新しいトークンで再送する', () async {
    final late = Completer<ResponseBody>();
    final server = Server();
    final (container, _) = await signedIn(server);
    final original = server.adapter.handler;
    server.adapter.handler = (request) =>
        request.path == '/late' &&
            request.headers['Authorization'] == 'Bearer access1'
        ? late.future
        : original(request);
    final client = container.read(apiClientProvider);

    final slow = client.get<Object?>('/late', (d) => d);
    await client.get<Object?>('/a', (d) => d);
    late.complete(apiError(401, 'AUTH-001', '認証に失敗しました。'));

    expect(await slow, '/late');
    expect(server.refreshCount, 2);
  });

  test('ログアウト後に届いた成功応答は捨てる', () async {
    final gate = Completer<ResponseBody>();
    final server = Server();
    final (container, _) = await signedIn(server);
    final original = server.adapter.handler;
    server.adapter.handler = (request) =>
        request.path == '/slow' ? gate.future : original(request);
    final result = container.read(apiClientProvider).get('/slow', (d) => d);
    final expectation = expectLater(result, throwsA(isA<ApiException>()));
    await settle();

    await container.read(sessionProvider.notifier).logout();
    gate.complete(ok('old data'));

    await expectation;
  });

  test('再発行の保存中にログアウトしたら再送せず、元の401を返す', () async {
    final server = Server();
    final storage = GatedStorage('refresh0');
    final container = await startSession(server.adapter, TokenStore(storage));
    server.expired = true;
    storage.gate = Completer<void>();

    final result = container.read(apiClientProvider).get('/a', (d) => d);
    final expectation = expectLater(
      result,
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 401)),
    );
    await settle();
    final logout = container.read(sessionProvider.notifier).logout();
    storage.gate!.complete();
    await logout;

    await expectation;
    expect(server.adapter.count('/a'), 1);
    expect(storage.value, isNull);
  });

  test('業務上の401では再発行しない', () async {
    final server = Server();
    final (container, _) = await signedIn(server);
    server.adapter.handler = (_) => apiError(401, 'PET-002', '権限がありません。');

    await expectLater(
      container.read(apiClientProvider).get('/a', (d) => d),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'PET-002')),
    );
    expect(server.adapter.count(refreshPath), 1);
  });

  test('API のコードが無い403はセッションを終了しない', () async {
    final server = Server(
      onRefresh: (_) => ResponseBody.fromString(
        '<html>blocked</html>',
        403,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      ),
    );
    final (container, store) = await signedIn(server);

    expect(await callThree(container), everyElement(isA<ApiException>()));
    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
    expect(store.value, 'refresh1');
  });

  test('壊れた JSON は「読み取れない」と表示する', () async {
    final server = Server();
    final (container, _) = await signedIn(server);
    server.adapter.handler = (_) => ResponseBody.fromString(
      '{broken',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

    await expectLater(
      container.read(apiClientProvider).get('/a', (d) => d),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message(ja),
          'message',
          ja.errorUnreadable,
        ),
      ),
    );
  });

  for (final (code, message, shown) in [
    ('AUTH-003', '無効なRefresh Tokenです。', 'ログインの有効期限が切れました。もう一度ログインしてください。'),
    ('AUTH-002', '利用停止中のアカウントです。', '利用停止中のアカウントです。'),
  ]) {
    test('$code で終了したときの説明', () async {
      final server = Server(onRefresh: (_) => apiError(401, code, message));
      final (container, _) = await signedIn(server);

      await callThree(container);

      expect(container.read(sessionProvider).message(ja), shown);
    });
  }

  test('保存先を読めなければログアウト状態、書けなくてもログインは続く', () async {
    final server = Server();
    final broken = TokenStore(BrokenStorage());
    final container = await startSession(server.adapter, broken);
    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(server.adapter.requests, isEmpty);

    final session = container.read(sessionProvider.notifier);
    await session.login('a@example.com', 'password');
    expect(container.read(sessionProvider).status, SessionStatus.signedIn);
    await session.logout();
    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
  });

  test('ログアウトはサーバーが失敗しても端末のトークンを消す', () async {
    final server = Server();
    final (container, store) = await signedIn(server);
    server.adapter.handler = (_) => apiError(401, 'AUTH-001', '認証に失敗しました。');

    await container.read(sessionProvider.notifier).logout();

    expect(container.read(sessionProvider).status, SessionStatus.signedOut);
    expect(store.value, isNull);
    await settle();
    expect(server.adapter.count(logoutPath), 1);
    // 失効のための再発行は1回だけ（起動時の1回と合わせて2回）
    expect(server.adapter.count(refreshPath), 2);
  });

  test('ログインの401は再発行せず、サーバーの応答を返す', () async {
    final adapter = FakeAdapter(
      (_) => apiError(403, 'AUTH-002', '利用停止中のアカウントです。'),
    );
    final container = await startSession(adapter, MemoryTokenStore());

    await expectLater(
      container
          .read(sessionProvider.notifier)
          .login('a@example.com', 'password'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message(ja),
          'message',
          '利用停止中のアカウントです。',
        ),
      ),
    );
    expect(adapter.requests, hasLength(1));
  });

  test('保存先への書き込みは呼び出し順に直列化される', () async {
    final storage = SlowStorage();
    final store = TokenStore(storage);

    await Future.wait([store.write('old'), store.delete()]);

    expect(storage.value, isNull);
  });
}

/// 書き込みだけが遅い保存先。
class SlowStorage implements FlutterSecureStorage {
  String? value;

  @override
  dynamic noSuchMethod(Invocation invocation) async {
    if (invocation.memberName == #write) {
      await settle();
      value = invocation.namedArguments[#value] as String?;
    } else if (invocation.memberName == #delete) {
      value = null;
    }
  }
}

class GatedStorage implements FlutterSecureStorage {
  GatedStorage(this.value);

  String? value;

  /// 設定すると、書き込みはこれが完了するまで終わらない。
  Completer<void>? gate;

  @override
  dynamic noSuchMethod(Invocation invocation) async {
    if (invocation.memberName == #write) {
      await gate?.future;
      value = invocation.namedArguments[#value] as String?;
    } else if (invocation.memberName == #delete) {
      value = null;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => value;
}

class BrokenStorage implements FlutterSecureStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('storage unavailable');
}
