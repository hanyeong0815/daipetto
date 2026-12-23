import 'package:dio/dio.dart';

import 'api_exception.dart';

typedef JsonParser<T> = T Function(dynamic data);

/// ログインセッションに紐づく API クライアント。
/// 共通の応答形式 `{success,data,code,message}` を解き、失敗は [ApiException] にする。
class ApiClient {
  ApiClient(this._dio, this.generation);

  static const generationKey = 'sessionGeneration';

  final Dio _dio;

  /// このクライアントが属するセッションの世代。世代が変わると要求は失敗する。
  final int generation;

  Future<T> get<T>(
    String path,
    JsonParser<T> parse, {
    Map<String, dynamic>? query,
  }) => _send('GET', path, parse, query: query);

  Future<T> post<T>(String path, JsonParser<T> parse, {Object? body}) =>
      _send('POST', path, parse, body: body);

  Future<T> put<T>(String path, JsonParser<T> parse, {Object? body}) =>
      _send('PUT', path, parse, body: body);

  Future<T> patch<T>(String path, JsonParser<T> parse, {Object? body}) =>
      _send('PATCH', path, parse, body: body);

  Future<void> delete(String path) => _send('DELETE', path, (_) {});

  Future<T> _send<T>(
    String method,
    String path,
    JsonParser<T> parse, {
    Object? body,
    Map<String, dynamic>? query,
  }) => unwrap(
    () => _dio.request<dynamic>(
      path,
      data: body,
      queryParameters: query,
      options: Options(method: method, extra: {generationKey: generation}),
    ),
    parse,
  );

  /// 応答の封筒を解く。認証APIなど、このクライアントを通さない呼び出しでも使う。
  static Future<T> unwrap<T>(
    Future<Response<dynamic>> Function() request,
    JsonParser<T> parse,
  ) async {
    try {
      final response = await request();
      final body = response.data;
      if (response.statusCode == 204) return parse(null);
      if (body is! Map || body['success'] != true) {
        final message = body is Map ? body['message'] : null;
        final rawCode = body is Map ? body['code'] : null;
        final code = rawCode is String ? rawCode : null;
        throw message is String
            ? ApiException(message, code: code, status: response.statusCode)
            : ApiException.local(
                ApiFailure.unreadable,
                code: code,
                status: response.statusCode,
              );
      }
      return parse(body['data']);
    } on ApiException {
      rethrow;
    } on DioException catch (e) {
      throw ApiException.from(e);
    } on TypeError {
      throw const ApiException.local(ApiFailure.unreadable);
    } on FormatException {
      throw const ApiException.local(ApiFailure.unreadable);
    }
  }
}
