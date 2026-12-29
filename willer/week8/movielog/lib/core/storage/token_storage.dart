import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStorage { // 토큰 저장, 조회, 삭제 규칙만 정함. 인증 코드는 실제 저장소 종류를 몰라도 됨
  Future<void> saveAccessToken(String token);
  Future<String?> readAccessToken();
  Future<void> deleteAccessToken();
}

class SecureTokenStorage implements TokenStorage { // iOS Keychain, Android Keystore에 암호화해서 저장
  SecureTokenStorage(this._storage);
  static const _accessTokenKey = 'movielog.access_token';
  final FlutterSecureStorage _storage;

  @override
  Future<void> saveAccessToken(String token) {
    return _storage.write(key: _accessTokenKey, value: token);
  }

  @override
  Future<String?> readAccessToken() {
    return _storage.read(key: _accessTokenKey); // 없으면 null
  }

  @override
  Future<void> deleteAccessToken() {
    return _storage.delete(key: _accessTokenKey);
  }
}
