import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../common/constants/app_key_local.dart';

class SessionTokenStore {
  SessionTokenStore._();

  static final instance = SessionTokenStore._();
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(storageNamespace: 'session_tokens'),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  String? _accessToken;
  String? get accessToken => _accessToken;

  // Tuần tự hóa để lượt lưu cũ không ghi đè thao tác đăng xuất.
  Future<void> _pending = Future.value();
  Future<T> _inOrder<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<void> save({required String accessToken, String? refreshToken}) =>
      _inOrder(() async {
        if (accessToken.trim().isEmpty ||
            refreshToken?.trim().isEmpty == true) {
          throw ArgumentError('Token không được để trống.');
        }
        if (refreshToken == null) {
          await _storage.delete(key: AppKeyLocal.keyRefreshToken);
        } else {
          await _storage.write(
            key: AppKeyLocal.keyRefreshToken,
            value: refreshToken,
          );
        }
        _accessToken = accessToken;
      });

  Future<String?> readRefreshToken() =>
      _inOrder(() => _storage.read(key: AppKeyLocal.keyRefreshToken));

  Future<void> clear() => _inOrder(() async {
    _accessToken = null;
    await _storage.delete(key: AppKeyLocal.keyRefreshToken);
  });
}
