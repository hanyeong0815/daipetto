import 'package:dio/dio.dart';

/// 画面に表示できるAPIエラー。[message] は日本語。
class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.status});

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is! DioException) return const ApiException(_unknown);
    if (error.error case final ApiException inner) return inner;

    final response = error.response;
    if (error.error is FormatException) {
      return ApiException(unreadable, status: response?.statusCode);
    }
    final body = response?.data;
    final text = body is Map ? body['message'] : null;
    final rawCode = body is Map ? body['code'] : null;
    final code = rawCode is String ? rawCode : null;
    if (text is String) {
      return ApiException(text, code: code, status: response?.statusCode);
    }
    final message = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => '通信がタイムアウトしました。時間をおいて再度お試しください。',
      DioExceptionType.connectionError ||
      DioExceptionType.unknown => 'サーバーに接続できません。通信環境を確認してください。',
      _ => _unknown,
    };
    return ApiException(message, code: code, status: response?.statusCode);
  }

  static const unreadable = 'サーバーの応答を読み取れませんでした。';
  static const _unknown = 'エラーが発生しました。時間をおいて再度お試しください。';

  final String message;
  final String? code;
  final int? status;

  @override
  String toString() => message;
}

/// 画面表示用のメッセージ。
String errorMessage(Object error) => ApiException.from(error).message;

/// 再取得に失敗しても、表示中のデータを残してよいか。
/// 権限を失った（403）・対象が無くなった（404）場合は残さない。
bool keepsData(Object? error) =>
    error == null ||
    !const {403, 404}.contains(ApiException.from(error).status);
