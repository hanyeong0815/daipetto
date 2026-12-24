import 'package:flutter/foundation.dart';

const _definedBaseUrl = String.fromEnvironment('API_BASE_URL');

/// API の接続先を決める。デバッグ以外（プロファイル・リリース）は指定必須かつ https のみ。
String resolveApiBaseUrl({
  String defined = _definedBaseUrl,
  bool isDebug = kDebugMode,
  TargetPlatform? platform,
}) {
  if (defined.isEmpty) {
    if (!isDebug) {
      throw StateError(
        'API_BASE_URL が指定されていません。--dart-define=API_BASE_URL=https://... を付けてビルドしてください。',
      );
    }
    return (platform ?? defaultTargetPlatform) == TargetPlatform.android
        ? 'http://10.0.2.2:8080'
        : 'http://localhost:8080';
  }
  final uri = Uri.tryParse(defined);
  if (uri == null ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw StateError('API_BASE_URL にユーザー情報・クエリ・フラグメントは指定できません。');
  }
  if (!isDebug && (uri.scheme != 'https' || uri.host.isEmpty)) {
    throw StateError('デバッグ以外の API_BASE_URL は https の URL を指定してください。');
  }
  return defined;
}
