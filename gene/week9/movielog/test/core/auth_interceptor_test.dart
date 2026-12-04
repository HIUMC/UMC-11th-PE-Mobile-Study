import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/core/network/auth_interceptor.dart';
import 'package:movielog/core/network/movie_log_client.dart';

import '../support/fake_server.dart';

void main() {
  late FakeServer server;
  late Dio dio;
  late List<int> expired;

  setUp(() {
    server = FakeServer()..intercept = (_) => FakeServer.ok(null);
    expired = [];
    dio = createAuthClient(
      AuthInterceptor(
        readSession: () => (token: 'jwt', version: 7),
        onSessionExpired: expired.add,
      ),
    )..httpClientAdapter = server;
  });

  Future<bool> sendsJwt(String method, String url) async {
    await dio.request<Object?>(url, options: Options(method: method));
    return server.requests.last.headers['Authorization'] == 'Bearer jwt';
  }

  test('v8 보호 경로에만 JWT를 붙인다', () async {
    expect(await sendsJwt('GET', '/v8/members/me'), isTrue);
    expect(await sendsJwt('POST', '/v8/ratings'), isTrue);
    expect(await sendsJwt('DELETE', '/v8/ratings/1'), isTrue);
    expect(await sendsJwt('GET', '/v8/favorites'), isTrue);
    expect(await sendsJwt('POST', '/v8/favorites'), isTrue);
    expect(await sendsJwt('GET', '/v8/favorites/550'), isTrue);
    expect(await sendsJwt('DELETE', '/v8/favorites/550'), isTrue);

    expect(await sendsJwt('POST', '/v8/auth/login'), isFalse);
    expect(await sendsJwt('POST', '/v8/members'), isFalse);
    expect(await sendsJwt('GET', '/v8/members/1/ratings'), isFalse);
    expect(await sendsJwt('GET', '/v8/favorites/abc'), isFalse);
    expect(await sendsJwt('GET', '/v7/members/me'), isFalse);
  });

  test('다른 호스트에는 경로가 같아도 JWT를 붙이지 않는다', () async {
    expect(
      await sendsJwt('GET', 'https://api.themoviedb.org/v8/favorites'),
      isFalse,
    );
  });

  test('만료 code일 때만 요청 시점의 세션 번호를 알린다', () async {
    Future<void> fail(int status, String code) async {
      server.intercept = (_) => FakeServer.error(status, code);
      await expectLater(
        dio.get<Object?>('/v8/favorites'),
        throwsA(isA<DioException>()),
      );
    }

    await fail(401, 'AUTH401_1');
    await fail(403, 'RATING403_1');
    await fail(500, 'COMMON500');
    expect(expired, isEmpty);

    await fail(401, 'AUTH401_2');
    await fail(401, 'AUTH401_3');
    await fail(401, 'AUTH401_4');
    expect(expired, [7, 7, 7]);
  });

  test('로그에 남길 값에서 토큰·비밀번호·개인정보를 가린다', () {
    final masked = maskSensitive({
      'email': 'a@a.com',
      'result': {'accessToken': 'jwt', 'nickname': '홍길동'},
      'items': [
        {'password': 'pw', 'movieId': 550},
      ],
    });

    expect(masked, {
      'email': '***',
      'result': {'accessToken': '***', 'nickname': '***'},
      'items': [
        {'password': '***', 'movieId': 550},
      ],
    });
    expect(
      maskUri(Uri.parse('https://x.com/v8/members/email/a%40a.com')),
      'https://x.com/v8/members/email/***',
    );
  });
}
