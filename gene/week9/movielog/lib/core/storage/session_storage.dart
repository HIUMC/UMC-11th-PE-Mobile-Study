import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// JWT와 회원 ID를 기기의 보안 저장소에 보관합니다.
/// SharedPreferences에는 이 값들을 저장하지 않습니다.
class SessionStorage {
  const SessionStorage([this._storage = const FlutterSecureStorage()]);

  static const _tokenKey = 'access_token';
  static const _memberIdsKey = 'member_ids';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  /// 회원가입 응답으로 받은 회원 ID를 이메일별로 읽습니다.
  Future<Map<String, int>> readMemberIds() async {
    final raw = await _storage.read(key: _memberIdsKey);
    if (raw == null) return {};
    return (jsonDecode(raw) as Map<String, dynamic>).cast<String, int>();
  }

  Future<void> writeMemberIds(Map<String, int> ids) =>
      _storage.write(key: _memberIdsKey, value: jsonEncode(ids));
}
