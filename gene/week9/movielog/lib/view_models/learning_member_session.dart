import 'package:flutter/foundation.dart';

import 'package:movielog/core/storage/session_storage.dart';

/// 회원가입 응답으로 받은 회원 ID를 이메일별로 기억합니다.
///
/// 유저별 평점 조회(`/v8/members/{memberId}/ratings`)에만 사용합니다.
/// 로그인·내 정보 응답에는 memberId가 없고 JWT에서 추측하지도 않으므로,
/// 이 기기에서 가입하지 않은 계정은 null입니다. 즐겨찾기에는 쓰지 않습니다.
class LearningMemberSession {
  LearningMemberSession(this._storage);

  final SessionStorage _storage;
  final Map<String, int> _memberIds = {};

  /// 저장소를 쓰지 못해도 로그인은 할 수 있어야 하므로 실패를 던지지 않습니다.
  Future<void> restore() async {
    try {
      final saved = await _storage.readMemberIds();
      // 읽는 동안 가입한 회원이 있으면 그 값을 유지합니다.
      _memberIds.addAll({...saved, ..._memberIds});
    } catch (error) {
      debugPrint('[회원 ID 복원 실패] ${error.runtimeType}');
    }
  }

  int? memberIdOf(String email) => _memberIds[email.trim().toLowerCase()];

  Future<void> save({required String email, required int memberId}) async {
    _memberIds[email.trim().toLowerCase()] = memberId;
    try {
      await _storage.writeMemberIds(_memberIds);
    } catch (error) {
      debugPrint('[회원 ID 저장 실패] ${error.runtimeType}');
    }
  }
}
