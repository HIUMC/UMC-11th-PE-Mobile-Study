import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:movielog/core/network/api_error.dart';
import 'package:movielog/core/network/auth_interceptor.dart';
import 'package:movielog/core/storage/session_storage.dart';
import 'package:movielog/core/utils/safe_notify.dart';
import 'package:movielog/data/models/member_info.dart';
import 'package:movielog/data/services/auth_service.dart';

enum AuthStatus { checking, signedOut, signedIn }

enum MemberLoadStatus { idle, loading, success, error }

/// 로그인 세션의 기준입니다. 토큰·세션 번호·내 정보를 함께 관리합니다.
class AuthViewModel extends ChangeNotifier with SafeNotify {
  AuthViewModel(this._storage);

  final SessionStorage _storage;

  // AuthService의 보호용 Dio가 이 ViewModel의 세션을 읽으므로 나중에 연결합니다.
  late final AuthService service;

  /// 로그인 여부가 바뀔 때만 알립니다. GoRouter의 refreshListenable로 사용합니다.
  /// 내 정보 로딩 같은 변화까지 알리면 Route의 extra가 사라질 수 있습니다.
  final ValueNotifier<AuthStatus> statusListenable = ValueNotifier(
    AuthStatus.checking,
  );
  AuthStatus get status => statusListenable.value;

  String? _token;

  /// 로그인·로그아웃·만료 때마다 올라갑니다.
  int get sessionVersion => _sessionVersion;
  int _sessionVersion = 0;

  /// 보호 요청에 쓸 값. 토큰과 세션 번호가 어긋나지 않게 한 번에 돌려줍니다.
  AuthSession get session => (token: _token, version: _sessionVersion);

  MemberInfo? member;
  MemberLoadStatus memberStatus = MemberLoadStatus.idle;

  bool isLoggingIn = false;

  /// 로그인 화면에 보여줄 문구 (로그인 실패, 세션 만료 등)
  String? message;

  /// 이전 세션의 토큰 삭제 작업. 새 토큰을 쓰기 전에 끝나기를 기다립니다.
  Future<void> _pendingDelete = Future.value();

  /// 앱을 시작할 때 저장된 토큰으로 로그인 상태를 복원합니다.
  Future<void> restore() async {
    String? token;
    try {
      token = await _storage.readToken();
    } catch (_) {
      message = '저장된 로그인 정보를 읽지 못했습니다. 다시 로그인해 주세요.';
    }
    if (isDisposed || status != AuthStatus.checking) return;
    if (token == null || token.isEmpty) {
      statusListenable.value = AuthStatus.signedOut;
      notifyIfAlive();
      return;
    }
    _startSession(token);
  }

  Future<void> login({required String email, required String password}) async {
    if (isLoggingIn || status != AuthStatus.signedOut) return;
    isLoggingIn = true;
    message = null;
    notifyIfAlive();
    try {
      final result = await service.login(email: email, password: password);
      await _pendingDelete;
      try {
        await _storage.writeToken(result.accessToken);
      } catch (_) {
        message = '로그인 정보를 저장하지 못했습니다. 다시 시도해 주세요.';
        return;
      }
      if (isDisposed) return;
      _startSession(result.accessToken);
    } on DioException catch (error) {
      message = switch (apiErrorCode(error)) {
        'AUTH401_1' => '이메일 또는 비밀번호가 올바르지 않습니다.',
        'COMMON400' => '이메일과 비밀번호를 다시 확인해 주세요.',
        _ => '로그인하지 못했습니다. 잠시 후 다시 시도해 주세요.',
      };
    } catch (_) {
      message = '로그인하지 못했습니다. 잠시 후 다시 시도해 주세요.';
    } finally {
      isLoggingIn = false;
      notifyIfAlive();
    }
  }

  Future<void> loadMember() async {
    if (status != AuthStatus.signedIn ||
        memberStatus == MemberLoadStatus.loading) {
      return;
    }
    final version = _sessionVersion;
    memberStatus = MemberLoadStatus.loading;
    notifyIfAlive();
    try {
      final info = await service.fetchMe();
      if (isDisposed || version != _sessionVersion) return;
      member = info;
      memberStatus = MemberLoadStatus.success;
    } catch (_) {
      // 만료(401)라면 Interceptor가 이미 세션을 정리해 번호가 달라져 있습니다.
      if (isDisposed || version != _sessionVersion) return;
      memberStatus = MemberLoadStatus.error;
    }
    notifyIfAlive();
  }

  Future<void> logout() => _endSession();

  /// 보호 요청이 만료·무효 토큰(AUTH401_2/3/4)으로 실패했을 때 호출됩니다.
  /// [version]이 현재 세션과 다르면 이전 세션의 늦은 응답이므로 무시합니다.
  void handleSessionExpired(int version) {
    if (version != _sessionVersion) return;
    _endSession(expiredMessage: '로그인이 만료되었습니다. 다시 로그인해 주세요.');
  }

  void _startSession(String token) {
    _token = token;
    _sessionVersion++;
    member = null;
    memberStatus = MemberLoadStatus.idle;
    message = null;
    statusListenable.value = AuthStatus.signedIn;
    notifyIfAlive();
    loadMember();
  }

  Future<void> _endSession({String? expiredMessage}) async {
    if (isDisposed || status != AuthStatus.signedIn) return;
    // 저장소 삭제를 기다리기 전에 메모리 상태부터 정리해, 한 번만 실행되게 합니다.
    _token = null;
    _sessionVersion++;
    member = null;
    memberStatus = MemberLoadStatus.idle;
    message = expiredMessage;
    statusListenable.value = AuthStatus.signedOut;
    notifyIfAlive();

    await (_pendingDelete = _deleteToken());
  }

  Future<void> _deleteToken() async {
    try {
      await _storage.deleteToken();
    } catch (_) {
      message = '기기에 저장된 로그인 정보를 지우지 못했습니다.';
      notifyIfAlive();
    }
  }

  @override
  void dispose() {
    statusListenable.dispose();
    super.dispose();
  }
}
