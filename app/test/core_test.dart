import 'package:daipetto/core/api/api_exception.dart';
import 'package:daipetto/core/config/app_config.dart';
import 'package:daipetto/core/date/jst.dart';
import 'package:daipetto/core/router/app_router.dart';
import 'package:daipetto/core/session/session.dart';
import 'package:daipetto/core/session/user_profile.dart';
import 'package:daipetto/features/auth/validators.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart' show ja;

void main() {
  group('JST', () {
    test('15:00 UTC で日本の日付が変わる', () {
      expect(
        formatDate(todayJst(now: DateTime.utc(2026, 12, 31, 14, 59, 59))),
        '2026-12-31',
      );
      expect(
        formatDate(todayJst(now: DateTime.utc(2026, 12, 31, 15))),
        '2027-01-01',
      );
    });

    test('残り日数は JST の今日が基準', () {
      final now = DateTime.utc(2026, 3, 1, 15);
      expect(daysUntil('2026-03-02', now: now), 0);
      expect(daysUntil('2026-03-01', now: now), -1);
      expect(daysUntil('2026-04-01', now: now), 30);
    });

    test('日時は JST で表示する', () {
      expect(
        formatDateTimeJst('2026-01-02T03:04:05+09:00'),
        '2026-01-02 03:04',
      );
      expect(formatDateTimeJst('2026-01-01T15:00:00Z'), '2026-01-02 00:00');
      expect(formatDateTimeJst('2026-01-02T03:04:05'), '2026-01-02 03:04');
    });

    test('存在しない日付は受け付けない', () {
      expect(() => parseDate('2026-02-30'), throwsFormatException);
      expect(() => parseDate('2026/02/01'), throwsFormatException);
    });
  });

  group('接続先の設定', () {
    String resolve(String defined, {bool debug = false}) => resolveApiBaseUrl(
      defined: defined,
      isDebug: debug,
      platform: TargetPlatform.android,
    );

    test('デバッグの既定値', () {
      expect(resolve('', debug: true), 'http://10.0.2.2:8080');
      expect(
        resolveApiBaseUrl(
          defined: '',
          isDebug: true,
          platform: TargetPlatform.iOS,
        ),
        'http://localhost:8080',
      );
    });

    test('デバッグ以外は指定必須で https のみ', () {
      expect(() => resolve(''), throwsStateError);
      expect(() => resolve('http://api.example.com'), throwsStateError);
      expect(() => resolve('api.example.com'), throwsStateError);
      expect(() => resolve('https://'), throwsStateError);
      expect(resolve('https://api.example.com'), 'https://api.example.com');
    });

    test('ユーザー情報・クエリ・フラグメントは拒否する', () {
      for (final url in [
        'https://user:pw@api.example.com',
        'https://api.example.com?a=1',
        'https://api.example.com#x',
      ]) {
        expect(() => resolve(url), throwsStateError, reason: url);
        expect(() => resolve(url, debug: true), throwsStateError, reason: url);
      }
    });
  });

  group('ルーターのガード', () {
    const loading = SessionState(SessionStatus.loading, 0);
    const offline = SessionState(SessionStatus.offline, 0);
    const out = SessionState(SessionStatus.signedOut, 0);
    SessionState signedIn(UserRole role) => SessionState(
      SessionStatus.signedIn,
      0,
      user: UserProfile(
        userId: 1,
        email: 'a@example.com',
        nickname: 'a',
        role: role,
        status: 'ACTIVE',
      ),
    );

    test('復元中と通信不可はスプラッシュ', () {
      expect(redirectFor(loading, '/home'), '/splash');
      expect(redirectFor(offline, '/login'), '/splash');
      expect(redirectFor(loading, '/splash'), isNull);
    });

    test('規約の本文は未ログインでも開ける', () {
      expect(redirectFor(out, '/terms'), isNull);
      expect(redirectFor(out, '/privacy'), isNull);
      expect(redirectFor(signedIn(UserRole.user), '/terms'), isNull);
      expect(redirectFor(loading, '/terms'), '/splash');
    });

    test('未ログインはログインと会員登録だけ', () {
      expect(redirectFor(out, '/pets/1'), '/login');
      expect(redirectFor(out, '/admin/users'), '/login');
      expect(redirectFor(out, '/splash'), '/login');
      expect(redirectFor(out, '/register'), isNull);
    });

    test('ログイン後の権限', () {
      final user = signedIn(UserRole.user);
      expect(redirectFor(user, '/login'), '/home');
      expect(redirectFor(user, '/splash'), '/home');
      expect(redirectFor(user, '/pets/1'), isNull);
      expect(redirectFor(user, '/admin/users'), '/home');
      expect(
        redirectFor(signedIn(UserRole.systemAdmin), '/admin/users'),
        isNull,
      );
    });
  });

  test('タイムアウトと接続不可は日本語の説明になる', () {
    final request = RequestOptions(path: '/a');
    expect(
      errorMessage(
        ja,
        DioException.receiveTimeout(
          timeout: const Duration(seconds: 10),
          requestOptions: request,
        ),
      ),
      contains('タイムアウト'),
    );
    expect(
      errorMessage(
        ja,
        DioException.connectionError(requestOptions: request, reason: 'x'),
      ),
      contains('接続できません'),
    );
  });

  test('code や message が文字列でなくても例外にしない', () {
    final request = RequestOptions(path: '/a');
    final error = ApiException.from(
      DioException.badResponse(
        statusCode: 403,
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: 403,
          data: {'code': 1, 'message': <String>[]},
        ),
      ),
    );
    expect(error.code, isNull);
    expect(error.status, 403);
    expect(error.message(ja), isNotEmpty);
  });

  test('登録の入力条件はサーバーと同じ', () {
    expect(validateEmail(ja, 'a@b'), isNull);
    expect(validateEmail(ja, 'ab'), isNotNull);
    expect(validateEmail(ja, '${'a' * 249}@x.com'), isNull);
    expect(validateEmail(ja, '${'a' * 250}@x.com'), isNotNull);
    expect(validateNewPassword(ja, 'abcde12'), isNotNull);
    expect(validateNewPassword(ja, 'abcdef12'), isNull);
    expect(validateNewPassword(ja, 'abcdefgh'), isNotNull);
    expect(validateNewPassword(ja, '12345678'), isNotNull);
    expect(validateNewPassword(ja, 'a1' * 36), isNull);
    expect(validateNewPassword(ja, '${'a1' * 36}a'), isNotNull);
    expect(validateNewPassword(ja, '${'あ' * 23}a12'), isNull);
    expect(validateNewPassword(ja, '${'あ' * 24}a1'), isNotNull);
    expect(validateLoginPassword(ja, 'x'), isNull);
    expect(validateNickname(ja, '  '), isNotNull);
    expect(validateNickname(ja, 'a' * 50), isNull);
    expect(validateNickname(ja, 'a' * 51), isNotNull);
  });
}
