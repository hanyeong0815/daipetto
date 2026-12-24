import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:daipetto/app.dart';
import 'package:daipetto/core/router/app_router.dart';
import 'package:daipetto/core/session/session.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daipetto/core/l10n.dart';

/// 通しテストは日本語で動かす。
final ja = lookupAppLocalizations(const Locale('ja'));

const apiUrl = String.fromEnvironment('API_BASE_URL');
const analysisDownUrl = String.fromEnvironment('ANALYSIS_DOWN_URL');
const suffix = String.fromEnvironment('E2E_SUFFIX');
const password = String.fromEnvironment('E2E_PASSWORD');
const otherPetId = int.fromEnvironment('E2E_OTHER_PET_ID');

String email(String name) => 'app-$name-$suffix@example.com';

/// アプリが送った要求1件。[status] が null の間は応答待ち。
class Call {
  Call(this.method, this.path, this.query);

  final String method;
  final String path;
  final Map<String, String> query;
  int? status;
  String? code;
  int doneAt = 0;

  @override
  String toString() => '$method $path $query -> $status ${code ?? ''}';
}

class Hold {
  Hold(this.path);

  final String path;
  final gate = Completer<void>();
  bool taken = false;
  bool delivered = false;
}

/// 実際の通信を記録し、指定した要求の保留・接続先の差し替えをする。
class Recorder implements HttpClientAdapter {
  final _inner = HttpClientAdapter();
  final calls = <Call>[];
  final holds = <Hold>[];
  bool analysisDown = false;
  int _sequence = 0;
  String? accessToken;
  String? refreshToken;
  DateTime? issuedAt;

  int get pending => calls.where((c) => c.doneAt == 0).length;

  Hold hold(String path) {
    final hold = Hold(path);
    holds.add(hold);
    return hold;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    final call = Call(options.method, path, options.uri.queryParameters);
    calls.add(call);
    final held = holds.where((h) => h.path == path && !h.taken).firstOrNull;
    held?.taken = true;
    final target = analysisDown && path.contains('/analysis/')
        ? options.copyWith(baseUrl: analysisDownUrl)
        : options;
    try {
      final response = await _inner.fetch(target, requestStream, cancelFuture);
      final bytes = await response.stream.fold<List<int>>(
        <int>[],
        (all, chunk) => all..addAll(chunk),
      );
      if (held != null) {
        await held.gate.future;
        held.delivered = true;
      }
      _read(call, response.statusCode, bytes);
      return ResponseBody.fromBytes(
        bytes,
        response.statusCode,
        headers: response.headers,
        statusMessage: response.statusMessage,
        isRedirect: response.isRedirect,
      );
    } finally {
      call.doneAt = ++_sequence;
    }
  }

  void _read(Call call, int status, List<int> bytes) {
    call.status = status;
    Object? body;
    try {
      body = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return;
    }
    if (body is! Map) return;
    call.code = body['code'] as String?;
    final data = body['data'];
    if (status == 200 && call.path.startsWith('/api/v1/auth/') && data is Map) {
      accessToken = data['accessToken'] as String?;
      refreshToken = data['refreshToken'] as String?;
      issuedAt = DateTime.now();
    }
  }

  @override
  void close({bool force = false}) {}
}

/// アプリを通さない直接の呼び出し。
Future<Response<dynamic>> direct(
  String method,
  String path, {
  String? token,
  Object? body,
}) async {
  final dio = Dio(BaseOptions(baseUrl: apiUrl, validateStatus: (_) => true));
  try {
    return await dio.request<dynamic>(
      path,
      data: body,
      options: Options(
        method: method,
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      ),
    );
  } finally {
    dio.close();
  }
}

Future<String> directLogin(String name) async {
  final response = await direct(
    'POST',
    '/api/v1/auth/login',
    body: {'email': email(name), 'password': password},
  );
  expect(response.statusCode, 200, reason: 'direct login of $name');
  return response.data['data']['accessToken'] as String;
}

class App {
  App(this.tester);

  final WidgetTester tester;
  final net = Recorder();

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(DaipettoApp)));

  String get location => container
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;

  /// 保存済みのログイン情報を消してアプリを起動し、ログイン画面まで進める。
  Future<void> start() async {
    await const FlutterSecureStorage().deleteAll();
    // 一覧の下の項目も組み立てられるように、縦に長い画面にする
    await tester.binding.setSurfaceSize(const Size(420, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [httpAdapterProvider.overrideWithValue(net)],
        child: const DaipettoApp(),
      ),
    );
    await see(find.text('ログイン'));
  }

  Future<void> until(
    bool Function() done,
    String what, {
    Duration timeout = const Duration(seconds: 20),
    void Function()? everyFrame,
  }) async {
    final end = DateTime.now().add(timeout);
    while (!done()) {
      if (DateTime.now().isAfter(end)) fail('timeout: $what');
      await tester.pump(const Duration(milliseconds: 50));
      everyFrame?.call();
    }
  }

  Future<void> frames([int millis = 600]) async {
    for (var i = 0; i < millis ~/ 50; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// 応答待ちが無くなり、画面の切り替えが終わるまで待つ。
  Future<void> settle() async {
    await frames(200);
    await until(() => net.pending == 0, 'pending requests');
    await frames();
  }

  Future<void> see(Finder finder) =>
      until(() => finder.evaluate().isNotEmpty, 'see $finder');

  Future<void> tap(Finder finder) async {
    await see(finder);
    await tester.ensureVisible(finder.first);
    await frames(100);
    await tester.tap(finder.first);
    await settle();
  }

  Future<void> text(String value) => tap(find.text(value));

  Future<void> enter(String label, String value) async {
    final field = find.widgetWithText(TextFormField, label);
    await see(field);
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
    await frames(100);
  }

  Future<void> login(String name, {String? secret}) async {
    await enter('メールアドレス', email(name));
    await enter('パスワード', secret ?? password);
    await tap(find.widgetWithText(FilledButton, 'ログイン'));
  }

  Future<void> signIn(String name) async {
    await start();
    await login(name);
    await see(find.textContaining('こんにちは、'));
    await settle();
  }

  Future<void> tab(String label) => tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );

  Future<void> push(String path) async {
    unawaited(container.read(routerProvider).push(path));
    await settle();
  }

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  /// 他のアプリから戻ったときと同じ通知を送る（ホームのデータを取り直す）。
  Future<void> resume() async {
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
    await settle();
  }

  Future<void> pull() async {
    await tester.flingFrom(const Offset(210, 200), const Offset(0, 1800), 2000);
    await frames(1000);
    await settle();
  }

  Future<void> logout() async {
    await tap(find.byTooltip('アカウントメニュー'));
    await text('ログアウト');
    await tap(find.widgetWithText(FilledButton, 'ログアウト'));
  }

  /// アプリの最新の Access Token での直接呼び出し。期限が近ければ先にアプリに再発行させる。
  Future<dynamic> elsewhere(String method, String path, [Object? body]) async {
    final age = DateTime.now().difference(net.issuedAt!);
    if (age > const Duration(seconds: 45)) {
      await Future<void>.delayed(const Duration(seconds: 62) - age);
      await container.read(apiClientProvider).get('/api/v1/users/me', (_) {});
    }
    final response = await direct(
      method,
      path,
      token: net.accessToken,
      body: body,
    );
    expect(response.statusCode, lessThan(300), reason: '$method $path');
    return response.data is Map ? response.data['data'] : null;
  }

  Iterable<Call> since(int index, [String? method, String? path]) => net.calls
      .skip(index)
      .where(
        (c) =>
            (method == null || c.method == method) &&
            (path == null || c.path == path),
      );

  double top(Finder finder) => tester.getTopLeft(finder.first).dy;

  void inOrder(List<String> texts, String reason) {
    for (final t in texts) {
      expect(find.text(t), findsWidgets, reason: reason);
    }
    final tops = [for (final t in texts) top(find.text(t))];
    expect(tops, [...tops]..sort(), reason: '$reason order of $texts');
  }

  Finder card(String title, Type type) =>
      find.ancestor(of: find.text(title), matching: find.byType(type));
}
