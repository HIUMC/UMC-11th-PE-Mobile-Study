import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/core/network/auth_interceptor.dart';
import 'package:movielog/core/network/movie_log_client.dart';
import 'package:movielog/core/session/auth_session_bridge.dart';
import 'package:movielog/data/services/auth_service.dart';
import 'package:movielog/view_models/auth_view_model.dart';

import '../support/fake_server.dart';

void main() {
  late FakeServer server;
  late FakeSessionStorage storage;
  late AuthViewModel auth;

  setUp(() {
    server = FakeServer();
    storage = FakeSessionStorage();
    auth = AuthViewModel(storage);
    auth.service = AuthService(
      publicClient: createMovieLogClient()..httpClientAdapter = server,
      authClient: createAuthClient(
        AuthInterceptor(
          readSession: () => auth.session,
          onSessionExpired: auth.handleSessionExpired,
        ),
      )..httpClientAdapter = server,
    );
  });

  Future<void> login(String email) async {
    await auth.login(email: email, password: 'pw');
    await pumpEventQueue();
  }

  test('로그인하면 토큰을 저장하고 내 정보를 불러온다', () async {
    await auth.restore();
    expect(auth.status, AuthStatus.signedOut);

    await login('a@a.com');

    expect(auth.status, AuthStatus.signedIn);
    expect(auth.member?.email, 'a@a.com');
    expect(storage.token, 'token-a@a.com');
  });

  test('로그인 실패(AUTH401_1)는 안내만 하고 세션을 바꾸지 않는다', () async {
    await auth.restore();
    final version = auth.sessionVersion;

    await auth.login(email: 'a@a.com', password: 'wrong');

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.sessionVersion, version);
    expect(auth.message, contains('올바르지 않습니다'));
  });

  test('저장된 토큰이 만료됐으면 로그아웃 상태가 되고 토큰을 지운다', () async {
    storage.token = 'token-a@a.com';
    server.intercept = (_) => FakeServer.error(401, 'AUTH401_4');

    await auth.restore();
    await pumpEventQueue();

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.message, contains('만료'));
    expect(storage.token, isNull);
  });

  test('같은 세션의 만료가 여러 번 와도 한 번만 정리한다', () async {
    await auth.restore();
    await login('a@a.com');
    final version = auth.sessionVersion;

    auth.handleSessionExpired(version);
    auth.handleSessionExpired(version);
    await pumpEventQueue();

    expect(storage.deleteCount, 1);
    expect(auth.sessionVersion, version + 1);
  });

  test('이전 계정의 늦은 401은 현재 계정을 로그아웃시키지 않는다', () async {
    await auth.restore();
    await login('a@a.com');
    final oldVersion = auth.sessionVersion;
    await auth.logout();
    await login('b@b.com');

    auth.handleSessionExpired(oldVersion);
    await pumpEventQueue();

    expect(auth.status, AuthStatus.signedIn);
    expect(auth.member?.email, 'b@b.com');
    expect(storage.token, 'token-b@b.com');
  });

  test('같은 이메일로 다시 로그인해도 SessionGuard는 새 세션으로 본다', () async {
    final bridge = AuthSessionBridge(
      authSignals: auth,
      sessionVersion: () => auth.sessionVersion,
      verifiedEmail: () => auth.member?.email,
    );
    await auth.restore();
    await login('a@a.com');
    final generation = bridge.guard.generation;
    expect(bridge.guard.isCurrent(generation, 'a@a.com'), isTrue);

    await auth.logout();
    expect(bridge.guard.accountId, isNull);
    await login('a@a.com');

    expect(bridge.guard.accountId, 'a@a.com');
    expect(bridge.guard.isCurrent(generation, 'a@a.com'), isFalse);
    bridge.dispose();
  });
}
