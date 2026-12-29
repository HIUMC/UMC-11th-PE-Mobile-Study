import 'package:dio/dio.dart';

import 'package:movielog/core/network/api_error.dart';

/// 요청에 쓸 JWT와, 그 JWT가 속한 세션 번호입니다.
typedef AuthSession = ({String? token, int version});

/// 보호 요청에만 JWT를 붙이고, 세션 만료 응답을 알립니다.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.readSession, required this.onSessionExpired});

  static const _sessionVersionKey = 'movielog.sessionVersion';

  /// 토큰과 세션 번호를 같은 시점의 값으로 한 번에 읽습니다.
  final AuthSession Function() readSession;

  /// 요청을 보낼 때의 세션 번호를 넘깁니다. 현재 세션인지는 받는 쪽에서 확인합니다.
  final void Function(int sessionVersion) onSessionExpired;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_isProtected(options)) {
      final session = readSession();
      options.extra[_sessionVersionKey] = session.version;
      if (session.token case final token?) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final version = err.requestOptions.extra[_sessionVersionKey];
    if (version is int &&
        err.response?.statusCode == 401 &&
        sessionExpiredCodes.contains(apiErrorCode(err))) {
      onSessionExpired(version);
    }
    handler.next(err);
  }

  // 보호 요청(JWT를 붙일 요청)인지 판단합니다.
  bool _isProtected(RequestOptions options) {
    // MovieLog 서버가 아닌 곳(TMDB 등)에는 JWT를 붙이지 않습니다.
    if (options.uri.host != 'workbook.devnoco.com') return false;
    final path = options.uri.path;
    final method = options.method.toUpperCase();

    // 로그인·회원가입·중복 확인·유저별 평점 조회는 보호 요청이 아닙니다.
    final w8Protected =
        path == '/v8/members/me' ||
        path == '/v8/ratings' ||
        path.startsWith('/v8/ratings/');

    // 즐겨찾기: 등록(POST)·목록(GET) / 여부 조회(GET)·해제(DELETE)
    final favorites =
        (path == '/v8/favorites' && (method == 'GET' || method == 'POST')) ||
        (RegExp(r'^/v8/favorites/[1-9]\d*$').hasMatch(path) &&
            (method == 'GET' || method == 'DELETE'));

    return w8Protected || favorites;
  }
}
