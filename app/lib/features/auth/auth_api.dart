import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/session/session.dart';

/// ログイン・ログアウトは [SessionController] が担当する。
class AuthApi {
  const AuthApi(this._client);

  final ApiClient _client;

  Future<void> register({
    required String email,
    required String password,
    required String nickname,
  }) => _client.post(
    '/api/v1/users',
    (_) {},
    body: {'email': email, 'password': password, 'nickname': nickname},
  );
}

final authApiProvider = Provider<AuthApi>(
  (ref) => AuthApi(ref.watch(apiClientProvider)),
);
