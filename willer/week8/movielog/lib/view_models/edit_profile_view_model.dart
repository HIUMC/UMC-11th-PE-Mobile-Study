import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../core/network/api_error.dart';
import '../data/services/member_api_service.dart';
import 'auth_view_model.dart';

enum EditProfileStatus { idle, saving, success, failure }

class EditProfileViewModel extends ChangeNotifier { // 닉네임 저장과 실패 분기. 성공하면 AuthViewModel.member를 교체
  EditProfileViewModel(this._memberApi, this._auth);
  final MemberApiService _memberApi;
  final AuthViewModel _auth;

  EditProfileStatus status = EditProfileStatus.idle;
  String? nicknameError; // 입력칸 아래에 보여줄 오류. 길이, 중복
  String? message; // Snackbar로 보여줄 오류. 네트워크 등 입력과 무관한 실패
  bool _disposed = false;

  String? validateNickname(String value) { // 서버에 보내기 전에 확인할 수 있는 규칙은 먼저 검사
    final nickname = value.trim();
    if (nickname.length < 2 || nickname.length > 12) {
      return '닉네임은 2~12자로 입력해 주세요.';
    }
    return null;
  }

  Future<bool> save(String input) async { // 성공하면 true. 화면이 pop 여부를 정함
    if (status == EditProfileStatus.saving) return false; // 중복 탭 방지
    final version = _auth.sessionVersion;
    if (_disposed || _auth.status != AuthStatus.signedIn || _auth.member == null) return false;

    final nickname = input.trim();
    nicknameError = validateNickname(nickname);
    message = null;
    if (nicknameError != null) {
      _notify();
      return false;
    }

    if (nickname == _auth.member?.nickname) { // 바뀐 게 없으면 요청 없이 완료
      status = EditProfileStatus.success;
      _notify();
      return true;
    }

    status = EditProfileStatus.saving;
    _notify();

    try {
      final updated = await _memberApi.updateNickname(nickname);
      if (_disposed || version != _auth.sessionVersion || _auth.status != AuthStatus.signedIn) return false;
      _auth.updateMember(updated); // 마이페이지가 새 닉네임을 바로 보여줌
      status = EditProfileStatus.success;
      _notify();
      return true;
    } on DioException catch (error) {
      if (_disposed || version != _auth.sessionVersion || _auth.status != AuthStatus.signedIn) return false;
      final code = apiErrorCode(error);
      status = EditProfileStatus.failure;
      switch (code) {
        case 'AUTH401_2' || 'AUTH401_3' || 'AUTH401_4':
          await _auth.expireSession(); // 안내와 이동은 로그인 화면과 Router가 처리
        case 'MEMBER409_1':
          nicknameError = '이미 사용 중인 닉네임이에요.'; // 입력값은 그대로 둠
        case 'COMMON400':
          nicknameError = apiErrorMessage(error) ?? '닉네임 형식을 확인해 주세요.';
        case 'MEMBER404_1':
          message = '회원 정보를 찾을 수 없어요.';
        default:
          message = '네트워크 상태를 확인하고 다시 시도해 주세요.'; // 로그아웃하지 않음
      }
    } catch (_) {
      if (_disposed || version != _auth.sessionVersion) return false;
      status = EditProfileStatus.failure;
      message = '알 수 없는 오류가 발생했어요.';
    }
    _notify();
    return false;
  }

  void _notify() { // 화면이 닫힌 뒤 도착한 응답이 notifyListeners를 부르지 않게 막음
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
