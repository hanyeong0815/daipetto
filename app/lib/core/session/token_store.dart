import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Refresh Token の保存先。書き込みは呼び出し順に直列化し、遅れた保存が古い値を復活させないようにする。
class TokenStore {
  TokenStore([
    this._storage = const FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  ]);

  static const _key = 'refreshToken';

  final FlutterSecureStorage _storage;
  Future<void> _tail = Future.value();

  Future<String?> read() => _enqueue(() => _storage.read(key: _key));

  Future<void> write(String token) =>
      _enqueue(() => _storage.write(key: _key, value: token));

  Future<void> delete() => _enqueue(() => _storage.delete(key: _key));

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final result = _tail.then((_) => operation());
    _tail = result.then<void>((_) {}, onError: (_) {});
    return result;
  }
}
