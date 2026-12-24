import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:daipetto/core/session/session.dart';
import 'package:daipetto/core/session/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import 'dart:ui';

import 'package:daipetto/core/l10n.dart';

/// 日本語の文言（既定の言語）。
final ja = lookupAppLocalizations(const Locale('ja'));

typedef FakeHandler = FutureOr<ResponseBody> Function(RequestOptions request);

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  FakeHandler handler;
  final requests = <({String path, String? auth, Object? body})>[];

  int count(String path) => requests.where((r) => r.path == path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add((
      path: options.path,
      auth: options.headers['Authorization'] as String?,
      body: options.data,
    ));
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody json(int status, Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

ResponseBody ok([Object? data]) =>
    json(200, {'success': true, 'data': data, 'code': null, 'message': null});

ResponseBody apiError(int status, String code, String message) => json(status, {
  'success': false,
  'data': null,
  'code': code,
  'message': message,
});

ResponseBody tokens(int n) =>
    ok({'accessToken': 'access$n', 'refreshToken': 'refresh$n'});

ResponseBody me({String role = 'ROLE_USER'}) => ok({
  'userId': 1,
  'email': 'a@example.com',
  'nickname': 'たろう',
  'role': role,
  'status': 'ACTIVE',
});

Never offline(RequestOptions request) => throw DioException.connectionError(
  requestOptions: request,
  reason: 'offline',
);

class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;

  @override
  Future<void> delete() async => value = null;
}

List<Override> fakeOverrides(FakeAdapter adapter, TokenStore store) => [
  apiBaseUrlProvider.overrideWithValue('http://test'),
  httpAdapterProvider.overrideWithValue(adapter),
  tokenStoreProvider.overrideWithValue(store),
];

/// 起動時の復元が終わるまで待ってから返す。
Future<ProviderContainer> startSession(
  FakeAdapter adapter,
  TokenStore store,
) async {
  final container = ProviderContainer.test(
    overrides: fakeOverrides(adapter, store),
    retry: (_, _) => null,
  );
  container.listen(sessionProvider, (_, _) {});
  for (var i = 0; i < 100; i++) {
    await settle();
    if (container.read(sessionProvider).status != SessionStatus.loading) break;
  }
  return container;
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));
