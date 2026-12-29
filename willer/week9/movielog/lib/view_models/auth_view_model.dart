import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../core/network/api_error.dart';
import '../core/storage/token_storage.dart';
import '../data/models/login_models.dart';
import '../data/models/member_info.dart';
import '../data/models/rating_dto.dart';
import '../data/services/auth_api_service.dart';
import '../data/services/member_api_service.dart';

enum AuthStatus { initializing, signedOut, authenticating, signedIn, retryRequired } // 토큰 확인 중, 로그아웃, 로그인 요청 중, 로그인됨, 확인 실패

enum MemberLoadStatus { idle, loading, success, error }

class AuthViewModel extends ChangeNotifier { // 로그인 상태와 내 정보를 앱 전체에서 같이 씀. Router가 status를 보고 화면을 정함
  AuthViewModel(this._authApi, this._memberApi, this._storage);
  final AuthApiService _authApi;
  final MemberApiService _memberApi;
  final TokenStorage _storage;

  AuthStatus status = AuthStatus.initializing;
  MemberInfo? member; // GET me로 받은 내 정보
  MemberLoadStatus memberStatus = MemberLoadStatus.idle;
  String? message; // 로그인 실패, 세션 확인 실패 문구
  bool sessionExpired = false; // 만료로 쫓겨난 경우만 true. 로그인 화면이 Snackbar를 한 번 띄우고 끔
  bool storageCleanupInProgress = false; // 토큰 삭제 중에는 새 로그인을 막음

  final List<RatingDto> sessionRatings = []; // 이번 로그인에서 등록한 평점. 토큰 기반 내 평점 목록 GET이 없어서 메모리에만 둠

  int _sessionVersion = 0; // 세션 번호표. 로그인, 로그아웃마다 올라가서 이전 세션의 늦은 응답을 버림
  int get sessionVersion => _sessionVersion;
  bool _disposed = false;
  Future<void>? _tokenWrite; // 진행 중인 토큰 저장. 삭제가 저장보다 먼저 끝나지 않게 기다림

  bool _isCurrent(int version) => !_disposed && version == _sessionVersion;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> restoreSession() async { // 앱 시작 시 저장된 토큰을 서버에 확인받아야 signedIn
    if (storageCleanupInProgress || _disposed) return;
    final version = ++_sessionVersion;
    status = AuthStatus.initializing;
    message = null;
    member = null;
    memberStatus = MemberLoadStatus.idle;
    sessionRatings.clear();
    _notify();
    try {
      final token = await _storage.readAccessToken();
      if (!_isCurrent(version)) return;
      if (token == null || token.isEmpty) {
        status = AuthStatus.signedOut; // 저장된 토큰이 없으면 로그인 화면으로
      } else {
        final verifiedMember = await _memberApi.fetchMe(); // 토큰이 있다는 것만으로 로그인 상태를 확정하지 않음
        if (!_isCurrent(version)) return;
        member = verifiedMember;
        memberStatus = MemberLoadStatus.success;
        status = AuthStatus.signedIn;
      }
    } on DioException catch (error) {
      if (!_isCurrent(version)) return;
      if (isSessionExpiredCode(apiErrorCode(error))) { // 토큰이 무효면 지우고 로그아웃
        await _clearCurrentSession(expired: true);
        return;
      }
      status = AuthStatus.retryRequired; // 네트워크 실패는 토큰을 지우지 않고 재시도
      message = '로그인 상태를 확인하지 못했어요. 다시 시도해 주세요.';
    } catch (_) {
      if (!_isCurrent(version)) return;
      status = AuthStatus.retryRequired;
      message = '인증 저장소를 읽지 못했어요. 다시 시도해 주세요.';
    }
    if (_isCurrent(version)) _notify();
  }

  Future<void> login(String email, String password) async {
    if (_disposed || storageCleanupInProgress || status == AuthStatus.authenticating) return;
    status = AuthStatus.authenticating;
    member = null;
    memberStatus = MemberLoadStatus.idle;
    sessionExpired = false;
    message = null;
    sessionRatings.clear();
    final version = ++_sessionVersion;
    _notify();
    try {
      final result = await _authApi.login(LoginRequest(email: email, password: password));
      if (!_isCurrent(version)) return;
      final writing = _storage.saveAccessToken(result.accessToken);
      _tokenWrite = writing;
      try {
        await writing;
      } finally {
        if (identical(_tokenWrite, writing)) _tokenWrite = null;
      }
      if (!_isCurrent(version)) return;
      status = AuthStatus.signedIn; // 내 정보는 MainScreen이 loadMember로 불러옴
    } on DioException catch (error) {
      if (!_isCurrent(version)) return;
      status = AuthStatus.signedOut;
      message = apiErrorCode(error) == 'AUTH401_1' // 이메일, 비밀번호 오류는 만료 처리 없이 Form 문구만
          ? '이메일 또는 비밀번호를 확인해 주세요.'
          : '로그인 요청에 실패했어요. 잠시 후 다시 시도해 주세요.';
    } catch (_) {
      if (!_isCurrent(version)) return;
      status = AuthStatus.signedOut;
      message = '로그인 정보를 안전하게 저장하지 못했어요.';
    }
    _notify();
  }

  Future<void> loadMember({bool force = false}) async {
    if (status != AuthStatus.signedIn) return;
    if (memberStatus == MemberLoadStatus.loading) return;
    if (member != null && !force) return; // 이미 있으면 다시 부르지 않음. 재시작 때는 restoreSession이 채워둠

    final version = _sessionVersion;
    memberStatus = MemberLoadStatus.loading;
    _notify();

    try {
      final me = await _memberApi.fetchMe();
      if (!_isCurrent(version)) return; // 로그아웃, 계정 전환 뒤 늦게 온 응답은 버림
      member = me;
      memberStatus = MemberLoadStatus.success;
    } on DioException catch (error) {
      if (!_isCurrent(version)) return;
      if (isSessionExpiredCode(apiErrorCode(error))) {
        await _clearCurrentSession(expired: true); // signedOut이 되면 Router가 /login으로 보냄
        return;
      }
      memberStatus = MemberLoadStatus.error; // 네트워크 실패는 로그아웃하지 않고 재시도
      message = '내 정보를 불러오지 못했어요.';
    } catch (_) {
      if (!_isCurrent(version)) return;
      memberStatus = MemberLoadStatus.error;
      message = '내 정보를 불러오지 못했어요.';
    }
    _notify();
  }

  void updateMember(MemberInfo updated) { // 프로필 수정 성공 응답으로 교체. GET me를 다시 부르지 않음
    if (_disposed || status != AuthStatus.signedIn) return;
    member = updated;
    _notify();
  }

  void addSessionRating(RatingDto rating) => sessionRatings.insert(0, rating); // 최신 등록이 위로

  void replaceSessionRating(RatingDto rating) {
    final index = sessionRatings.indexWhere((item) => item.ratingId == rating.ratingId);
    if (index != -1) sessionRatings[index] = rating;
  }

  void removeSessionRating(int ratingId) => sessionRatings.removeWhere((item) => item.ratingId == ratingId);

  Future<void> logout() => _clearCurrentSession(expired: false); // 직접 로그아웃은 만료 안내를 띄우지 않음

  Future<void> expireSession() => _clearCurrentSession(expired: true); // 다른 ViewModel이 401을 받았을 때 부르는 공개 진입점

  void consumeSessionExpired() { // 안내를 한 번 보여준 뒤 끔
    sessionExpired = false;
  }

  Future<void> _clearCurrentSession({required bool expired}) async {
    if (_disposed || storageCleanupInProgress) return; // 동시에 여러 401이 와도 한 번만 정리
    final version = ++_sessionVersion;
    storageCleanupInProgress = true;
    member = null;
    memberStatus = MemberLoadStatus.idle;
    sessionRatings.clear();
    sessionExpired = expired;
    status = AuthStatus.signedOut; // 화면 이동은 직접 하지 않고 Router가 status를 보고 처리
    message = null;
    _notify();
    try {
      try {
        await _tokenWrite; // 진행 중이던 저장을 기다린 뒤 삭제
      } catch (_) {
        // 저장이 실패했어도 삭제는 시도
      }
      await _storage.deleteAccessToken();
    } catch (_) {
      if (_isCurrent(version)) {
        message = '저장된 인증 정보를 지우지 못했어요. 앱 재실행 전에 저장소 상태를 확인해 주세요.';
      }
    } finally {
      storageCleanupInProgress = false;
      if (_isCurrent(version)) _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionVersion++;
    super.dispose();
  }
}
