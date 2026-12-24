import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../config/app_config.dart';
import 'token_store.dart';
import 'user_profile.dart';
import '../l10n.dart';

enum SessionStatus {
  /// 起動時の復元中、またはログアウト処理中。
  loading,
  signedOut,
  signedIn,

  /// 保存済みのログイン情報はあるが、通信できず確認できていない。再試行できる。
  offline,
}

/// サーバーの応答によらない、ログイン画面に出す知らせ。
enum SessionNotice { expired, withdrawn }

class SessionState {
  const SessionState(this.status, this.generation, {this.user, this.cause});

  final SessionStatus status;

  /// ログイン・ログアウトのたびに増える世代番号。
  final int generation;
  final UserProfile? user;

  /// ログイン画面や再試行画面に出す説明の元（[SessionNotice] か [ApiException]）。
  /// 文言は持たず、表示の時点の言語で [message] から作る。
  final Object? cause;

  String? message(AppLocalizations l10n) => switch (cause) {
    SessionNotice.expired => l10n.sessionExpired,
    SessionNotice.withdrawn => l10n.withdrawalDone,
    final ApiException error => error.message(l10n),
    _ => null,
  };
}

final apiBaseUrlProvider = Provider<String>((ref) => resolveApiBaseUrl());
final httpAdapterProvider = Provider<HttpClientAdapter>(
  (ref) => HttpClientAdapter(),
);
final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());
final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

/// API を呼ぶ唯一の入口。
/// ユーザー固有の Provider は必ず `FutureProvider.autoDispose` などの autoDispose にして
/// この Provider を `ref.watch` する。ログアウト・アカウント切替で作り直され、古い応答は捨てられる。
final apiClientProvider = Provider<ApiClient>((ref) {
  final generation = ref.watch(sessionProvider.select((s) => s.generation));
  return ApiClient(ref.read(sessionProvider.notifier).dio, generation);
});

typedef _Tokens = ({String access, String refresh});

/// サーバーがトークンを拒否した応答。プロキシの HTML 403 など API のコードが無いものは一時的な失敗とする。
bool _isRejection(ApiException e) =>
    const [400, 401, 403].contains(e.status) &&
    ((e.code?.startsWith('AUTH-') ?? false) || e.code == 'VALIDATION-001');

/// 世代が古くなった処理の打ち切りに使う。
class _StaleSession implements Exception {
  const _StaleSession();
}

class SessionController extends Notifier<SessionState> {
  static const _tokenKey = 'sessionToken';
  static const _retriedKey = 'retried';

  /// 認証が必要な API 用（Bearer 付与と 401 の再発行）。
  late final Dio dio;

  /// ログイン・再発行・ログアウト用。インターセプターを持たないので再発行が連鎖しない。
  late final Dio _authDio;
  late TokenStore _store;

  String? _accessToken;
  String? _refreshToken;
  int _generation = 0;
  Future<void>? _refreshing;

  /// 送信中の再発行。ログアウト時は、その結果の新しいトークンまで失効させる。
  Future<_Tokens>? _rotating;

  /// 裏で実行中のサーバー側ログアウト。
  Future<void>? _revoking;
  CancelToken _revokeCancel = CancelToken();

  /// 次のログインが、実行中のサーバー側ログアウトを待つ上限。
  Duration logoutWait = const Duration(seconds: 5);

  @override
  SessionState build() {
    final options = BaseOptions(
      baseUrl: ref.read(apiBaseUrlProvider),
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      contentType: Headers.jsonContentType,
    );
    final adapter = ref.read(httpAdapterProvider);
    _store = ref.read(tokenStoreProvider);
    _authDio = Dio(options)..httpClientAdapter = adapter;
    dio = Dio(options)..httpClientAdapter = adapter;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _onRequest,
        onResponse: _onResponse,
        onError: _onError,
      ),
    );
    scheduleMicrotask(_restore);
    return const SessionState(SessionStatus.loading, 0);
  }

  /// 失敗は [ApiException] を投げる。
  Future<void> login(String email, String password) async {
    final generation = _newGeneration();
    _clearTokens();
    state = SessionState(SessionStatus.signedOut, generation);
    // サーバーのログアウトはユーザーの全トークンを失効させるため、新しいログインより先に終わらせる
    await _awaitRevoke();
    if (generation != _generation) return;

    final tokens = await ApiClient.unwrap(
      () => _authDio.post<dynamic>(
        '/api/v1/auth/login',
        data: {'email': email, 'password': password},
      ),
      _parseTokens,
    );
    if (generation != _generation) return;
    await _saveTokens(tokens);
    await _loadProfile(generation);
  }

  /// 端末のトークンを先に破棄してログアウト状態にする。サーバー側の失効は裏で行う。
  Future<void> logout() async {
    final access = _accessToken;
    final refresh = _refreshToken;
    final rotating = _rotating;
    final generation = _newGeneration();
    _clearTokens();
    state = SessionState(SessionStatus.loading, generation);

    final deleted = _deleteStoredToken();
    final cancel = _revokeCancel;
    _revoking = Future.wait([
      ?_revoking,
      deleted.then((_) => _revoke(access, refresh, rotating, cancel)),
    ]).then<void>((_) {});
    await deleted;
    if (generation != _generation) return;
    state = SessionState(SessionStatus.signedOut, generation);
  }

  /// 退会する。成功したら端末のトークンを破棄する（サーバー側は退会の処理で失効済み）。
  /// 失敗は [ApiException] を投げ、ログイン状態は変えない。
  Future<void> withdraw(String password) async {
    final generation = _generation;
    await ApiClient(
      dio,
      generation,
    ).post('/api/v1/users/me/withdrawal', (_) {}, body: {'password': password});
    if (generation != _generation) return;
    await _expire(SessionNotice.withdrawn);
  }

  /// サーバー側の失効。セッションの状態や保存先には触れない。失敗は無視する。
  Future<void> _revoke(
    String? access,
    String? refresh,
    Future<_Tokens>? rotating,
    CancelToken cancel,
  ) async {
    Future<void> send(String token) => _authDio.post<dynamic>(
      '/api/v1/auth/logout',
      options: Options(headers: {'Authorization': 'Bearer $token'}),
      cancelToken: cancel,
    );
    try {
      if (rotating != null) {
        try {
          (access: access, refresh: refresh) = await rotating;
        } on ApiException {
          // 再発行に失敗した場合は、手元のトークンで失効を試みる
        }
      }
      // 次のログインが始まった後は送らない（新しいセッションまで失効するため）
      if (cancel.isCancelled) return;
      if (access != null) {
        try {
          await send(access);
          return;
        } on DioException catch (e) {
          if (e.response?.statusCode != 401) return;
        }
      }
      // Access Token が期限切れか無い場合は、1回だけ再発行して失効させる。結果は保存しない
      if (refresh == null || cancel.isCancelled) return;
      final tokens = await _requestTokens(refresh, cancel);
      if (cancel.isCancelled) return;
      await send(tokens.access);
    } catch (_) {
      // 端末側は破棄済み。サーバーのトークンは有効期限まで残る
    }
  }

  Future<void> _awaitRevoke() async {
    final pending = _revoking;
    if (pending == null) return;
    final cancel = _revokeCancel;
    await pending.timeout(
      logoutWait,
      onTimeout: () {
        cancel.cancel();
        _revokeCancel = CancelToken();
      },
    );
    if (identical(_revoking, pending)) _revoking = null;
  }

  /// [SessionStatus.offline] からの再試行。
  Future<void> retry() async {
    if (state.status != SessionStatus.offline) return;
    state = SessionState(SessionStatus.loading, _generation);
    if (_accessToken == null) {
      await _restore();
    } else {
      await _loadProfile(_generation);
    }
  }

  Future<void> _restore() async {
    final generation = _generation;
    if (_refreshToken == null) {
      String? stored;
      try {
        stored = await _store.read();
      } catch (_) {
        stored = null;
      }
      if (generation != _generation) return;
      _refreshToken = stored;
    }
    if (_refreshToken == null) {
      state = SessionState(SessionStatus.signedOut, generation);
      return;
    }
    try {
      await _refresh();
    } on _StaleSession {
      return;
    } catch (e) {
      // 拒否された場合は _doRefresh がセッションを破棄済みで、世代が変わっている
      if (generation == _generation) {
        state = SessionState(
          SessionStatus.offline,
          generation,
          cause: ApiException.from(e),
        );
      }
      return;
    }
    await _loadProfile(generation);
  }

  Future<void> _loadProfile(int generation) async {
    if (generation != _generation) return;
    try {
      final user = await ApiClient(dio, generation).get(
        '/api/v1/users/me',
        (data) => UserProfile.fromJson(data as Map<String, dynamic>),
      );
      if (generation != _generation) return;
      state = SessionState(SessionStatus.signedIn, generation, user: user);
    } catch (e) {
      if (generation != _generation) return;
      state = SessionState(
        SessionStatus.offline,
        generation,
        cause: ApiException.from(e),
      );
    }
  }

  /// 同時に呼ばれても再発行は1回だけで、全員が同じ成否を受け取る。
  Future<void> _refresh() {
    final running = _refreshing;
    if (running != null) return running;
    late final Future<void> started;
    started = _doRefresh(_generation).whenComplete(() {
      if (identical(_refreshing, started)) _refreshing = null;
    });
    return _refreshing = started;
  }

  Future<void> _doRefresh(int generation) async {
    final token = _refreshToken;
    if (token == null) throw const _StaleSession();
    final request = _requestTokens(token);
    _rotating = request;
    final _Tokens tokens;
    try {
      tokens = await request;
    } on ApiException catch (e) {
      if (generation != _generation) throw const _StaleSession();
      // サーバーが拒否した場合だけログアウトする。通信断や 5xx ではトークンを残す
      if (_isRejection(e)) {
        await _expire(e.code == 'AUTH-002' ? e : SessionNotice.expired);
      }
      rethrow;
    } finally {
      if (identical(_rotating, request)) _rotating = null;
    }
    if (generation != _generation) throw const _StaleSession();
    await _saveTokens(tokens);
  }

  Future<_Tokens> _requestTokens(String refreshToken, [CancelToken? cancel]) =>
      ApiClient.unwrap(
        () => _authDio.post<dynamic>(
          '/api/v1/auth/refresh',
          data: {'refreshToken': refreshToken},
          cancelToken: cancel,
        ),
        _parseTokens,
      );

  Future<void> _expire(Object cause) async {
    final generation = _newGeneration();
    _clearTokens();
    state = SessionState(SessionStatus.signedOut, generation, cause: cause);
    await _deleteStoredToken();
  }

  static _Tokens _parseTokens(dynamic data) => (
    access: (data as Map)['accessToken'] as String,
    refresh: data['refreshToken'] as String,
  );

  int _newGeneration() {
    _refreshing = null;
    _rotating = null;
    return ++_generation;
  }

  void _clearTokens() {
    _accessToken = null;
    _refreshToken = null;
  }

  Future<void> _saveTokens(_Tokens tokens) async {
    _accessToken = tokens.access;
    _refreshToken = tokens.refresh;
    try {
      await _store.write(tokens.refresh);
    } catch (_) {
      // 保存できなくてもこの起動中は使える。次回起動時は、このTokenでさらに再発行していなければ、
      // 保存済みの直前のTokenで続けられる（docs/09 §3-5）
    }
  }

  Future<void> _deleteStoredToken() async {
    try {
      await _store.delete();
    } catch (_) {
      // メモリ上は破棄済み。保存分が残った場合、次回起動時に使われ得る（サーバー側の失効は別途試みる）
    }
  }

  bool _isStale(RequestOptions options) =>
      options.extra[ApiClient.generationKey] != _generation;

  DioException _staleError(RequestOptions options) => DioException(
    requestOptions: options,
    type: DioExceptionType.cancel,
    error: const ApiException.local(ApiFailure.sessionChanged),
  );

  void _onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // 古いセッションの要求に、新しいユーザーのトークンを付けて送らない
    if (_isStale(options)) return handler.reject(_staleError(options));
    final token = _accessToken;
    // ログアウトの途中で、残っている画面の購読が取り直そうとしても送らない。
    // Token なしで呼べるのは会員登録だけ（世代0は起動直後で、認証が要る画面はまだ無い）。
    // エラーを返すと、消えていく画面に一瞬表示されるので、応答しないままにする
    if (token == null && _generation > 0 && options.path != '/api/v1/users') {
      return;
    }
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
      options.extra[_tokenKey] = token;
    }
    handler.next(options);
  }

  void _onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (_isStale(response.requestOptions)) {
      return handler.reject(_staleError(response.requestOptions));
    }
    handler.next(response);
  }

  Future<void> _onError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final options = error.requestOptions;
    final usedToken = options.extra[_tokenKey];
    final body = error.response?.data;
    final code = body is Map ? body['code'] : null;
    // PET-002 などの業務上の 401 は再発行せず、そのまま呼び出し元へ返す
    if (error.response?.statusCode != 401 ||
        (code is String && code != 'AUTH-001') ||
        usedToken == null ||
        options.extra[_retriedKey] == true ||
        _isStale(options)) {
      return handler.next(error);
    }
    // 別の要求がすでに再発行していれば、その新しいトークンで再送するだけでよい
    if (usedToken == _accessToken) {
      try {
        await _refresh();
      } on ApiException catch (e) {
        return handler.next(
          _isRejection(e)
              ? error
              : DioException(requestOptions: options, error: e),
        );
      } on _StaleSession {
        return handler.next(error);
      }
    }
    if (_isStale(options)) return handler.next(error);
    options.extra[_retriedKey] = true;
    try {
      handler.resolve(await dio.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
