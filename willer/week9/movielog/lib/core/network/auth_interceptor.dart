import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

class AuthInterceptor extends Interceptor { // 보호 API 요청에만 Bearer 토큰을 붙이는 검문소
  AuthInterceptor(this._storage);
  final TokenStorage _storage;

  bool _isProtected(RequestOptions options) { // 워크북 서버의 보호 경로만 대상. TMDB 같은 다른 호스트에는 토큰을 안 붙임
    if (options.uri.host != 'workbook.devnoco.com') return false;
    final path = options.uri.path;
    final method = options.method.toUpperCase();

    final memberAndRating = path == '/v8/members/me' || // 로그인, 회원가입, 중복 확인은 보호 요청이 아님
        path == '/v8/ratings' ||
        path.startsWith('/v8/ratings/');

    final favorites = (path == '/v8/favorites' && (method == 'GET' || method == 'POST')) || // 목록 조회, 등록
        (RegExp(r'^/v8/favorites/[1-9]\d*$').hasMatch(path) && (method == 'GET' || method == 'DELETE')); // 여부 조회, 해제. 경로 끝은 movieId

    final movieRecord = path == '/v8/movie-records' && method == 'POST'; // 평점과 즐겨찾기 함께 저장

    return memberAndRating || favorites || movieRecord;
  }

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_isProtected(options)) { // 공개 요청은 그대로 통과. 토큰이 엉뚱한 곳으로 새지 않음
      handler.next(options);
      return;
    }
    options.headers.remove('Authorization'); // 이전 요청의 토큰을 다시 쓰지 않음
    try {
      final token = await _storage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token'; // 토큰이 없으면 붙이지 않고 보내서 서버가 AUTH401_2로 답함
      }
      handler.next(options);
    } catch (_) {
      handler.reject(DioException( // 서버 401과 기기 저장소 실패는 다른 오류라 따로 거절
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: StateError('인증 저장소를 읽지 못했습니다.'),
      ));
    }
  }
}
