import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:movielog/core/network/auth_interceptor.dart';

/// 로그인·회원가입·중복 확인처럼 JWT가 필요 없는 요청에 사용합니다.
Dio createMovieLogClient() => _createClient();

/// 내 정보·평점·즐겨찾기처럼 JWT가 필요한 요청에 사용합니다.
Dio createAuthClient(AuthInterceptor authInterceptor) =>
    _createClient(authInterceptor);

Dio _createClient([AuthInterceptor? authInterceptor]) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://workbook.devnoco.com',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );
  if (authInterceptor != null) dio.interceptors.add(authInterceptor);

  // 디버그 실행에서만 요청과 응답을 콘솔에 남깁니다. Header(JWT)는 남기지 않습니다.
  if (kDebugMode) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          debugPrint(
            '[MovieLog 요청] ${options.method} ${maskUri(options.uri)} '
            '${maskSensitive(options.data) ?? ''}',
          );
          handler.next(options);
        },
        onResponse: (response, handler) {
          debugPrint(
            '[MovieLog 응답] ${response.statusCode} '
            '${response.requestOptions.method} '
            '${maskUri(response.requestOptions.uri)} '
            '${maskSensitive(response.data)}',
          );
          handler.next(response);
        },
        onError: (error, handler) {
          debugPrint(
            '[MovieLog 오류] ${error.response?.statusCode} '
            '${error.requestOptions.method} '
            '${maskUri(error.requestOptions.uri)} '
            '${maskSensitive(error.response?.data) ?? error.type.name}',
          );
          handler.next(error);
        },
      ),
    );
  }
  return dio;
}

const _sensitiveKeys = {'password', 'accessToken', 'email', 'nickname'};

/// 비밀번호·토큰·개인정보가 로그에 남지 않게 가립니다.
@visibleForTesting
Object? maskSensitive(Object? data) {
  return switch (data) {
    Map() => {
      for (final MapEntry(:key, :value) in data.entries)
        key: _sensitiveKeys.contains(key) ? '***' : maskSensitive(value),
    },
    List() => [for (final item in data) maskSensitive(item)],
    _ => data,
  };
}

/// 중복 확인 경로에 들어가는 이메일·닉네임을 가립니다.
@visibleForTesting
String maskUri(Uri uri) => uri.toString().replaceFirstMapped(
  RegExp(r'(/members/(?:email|nickname)/)[^/?]+'),
  (match) => '${match[1]}***',
);
