import 'package:dio/dio.dart';

import '../l10n.dart';
import 'server_error_text.dart';

/// サーバーの文言が無い失敗。
enum ApiFailure { timeout, connection, unreadable, sessionChanged, unknown }

/// 画面に表示できるAPIエラー。文言は表示の時点で [message] から作る。
class ApiException implements Exception {
  /// サーバーが返した [serverMessage]（日本語）を持つエラー。
  const ApiException(String this.serverMessage, {this.code, this.status})
    : failure = null;

  const ApiException.local(ApiFailure this.failure, {this.code, this.status})
    : serverMessage = null;

  factory ApiException.from(Object error) {
    const unknown = ApiException.local(ApiFailure.unknown);
    if (error is ApiException) return error;
    if (error is! DioException) return unknown;
    if (error.error case final ApiException inner) return inner;

    final response = error.response;
    if (error.error is FormatException) {
      return ApiException.local(
        ApiFailure.unreadable,
        status: response?.statusCode,
      );
    }
    final body = response?.data;
    final text = body is Map ? body['message'] : null;
    final rawCode = body is Map ? body['code'] : null;
    final code = rawCode is String ? rawCode : null;
    if (text is String) {
      return ApiException(text, code: code, status: response?.statusCode);
    }
    final failure = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => ApiFailure.timeout,
      DioExceptionType.connectionError ||
      DioExceptionType.unknown => ApiFailure.connection,
      _ => ApiFailure.unknown,
    };
    return ApiException.local(
      failure,
      code: code,
      status: response?.statusCode,
    );
  }

  final String? serverMessage;
  final ApiFailure? failure;
  final String? code;
  final int? status;

  /// 画面表示用の文言。
  String message(AppLocalizations l10n) => switch (failure) {
    null => serverErrorText(l10n, code, serverMessage!),
    ApiFailure.timeout => l10n.errorTimeout,
    ApiFailure.connection => l10n.errorConnection,
    ApiFailure.unreadable => l10n.errorUnreadable,
    ApiFailure.sessionChanged => l10n.errorSessionChanged,
    ApiFailure.unknown => l10n.errorUnknown,
  };

  @override
  String toString() => serverMessage ?? failure!.name;
}

/// 画面表示用のメッセージ。
String errorMessage(AppLocalizations l10n, Object error) =>
    ApiException.from(error).message(l10n);

/// 再取得に失敗しても、表示中のデータを残してよいか。
/// 権限を失った（403）・対象が無くなった（404）場合は残さない。
bool keepsData(Object? error) =>
    error == null ||
    !const {403, 404}.contains(ApiException.from(error).status);
