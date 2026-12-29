import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

class AuthInterceptor extends Interceptor { // 보호 API 요청에만 Bearer 토큰을 붙이는 검문소
  AuthInterceptor(this._storage);
  final TokenStorage _storage;

  bool _isProtected(RequestOptions options) { // 워크북 서버의 내 정보, 평점 쓰기 경로만 보호 대상
    final path = options.uri.path;
    return options.uri.host == 'workbook.devnoco.com' &&
        (path == '/v7/members/me' || path == '/v7/ratings' || path.startsWith('/v7/ratings/'));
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
