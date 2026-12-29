import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

BaseOptions _movieLogOptions() { // 공개용, 보호용 Client가 같이 쓰는 기본 설정
  return BaseOptions(
    baseUrl: 'https://workbook.devnoco.com',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  );
}

Dio createMovieLogClient() { // 워크북 서버용 Dio. TMDB Client와 주소, 헤더가 달라서 따로 만듦
  return Dio(_movieLogOptions()); // 공개 요청용. 로그인, 회원가입, 중복 확인, 유저별 평점 조회. Interceptor 없음
}

Dio createAuthMovieLogClient(TokenStorage storage) { // 보호 요청용. 내 정보, 평점 등록, 수정, 삭제
  final dio = Dio(_movieLogOptions());
  dio.interceptors.add(AuthInterceptor(storage)); // 이 Client를 지나는 보호 요청에 토큰을 붙임
  return dio;
}
