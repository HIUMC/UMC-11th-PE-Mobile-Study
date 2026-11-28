import 'package:flutter/foundation.dart'; // Listenable 사용 가능

import 'session_guard.dart';

class AuthSessionBridge { // AuthViewModel의 상태 변화를 SessionGuard에 전달만 함. 인증 상태의 기준은 AuthViewModel
  AuthSessionBridge({
    required this.authSignals,
    required this.sessionVersion,
    required this.verifiedEmail,
  }) {
    authSignals.addListener(_sync);
    _sync(); // 만들어지는 시점의 상태도 바로 반영
  }

  final Listenable authSignals; // 알림을 보내는 쪽. AuthViewModel
  final int Function() sessionVersion; // 로그인, 로그아웃마다 바뀌는 세션 번호
  final String? Function() verifiedEmail; // signedIn이고 내 정보까지 받은 뒤에만 email, 그 전에는 null
  final guard = SessionGuard();
  int? _seenVersion;
  String? _seenEmail;
  bool _disposed = false;

  void _sync() {
    if (_disposed) return;
    final version = sessionVersion();
    final email = verifiedEmail();
    if (version == _seenVersion && email == _seenEmail) return; // 닉네임 수정처럼 세션과 상관없는 알림은 무시
    _seenVersion = version;
    _seenEmail = email;
    guard.invalidate();
    if (email != null) guard.startSession(email);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    authSignals.removeListener(_sync);
    guard.invalidate();
  }
}
