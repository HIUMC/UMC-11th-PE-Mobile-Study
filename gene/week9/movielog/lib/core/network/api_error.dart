import 'package:dio/dio.dart';

/// 세션을 정리해야 하는 code입니다. 로그인 실패(AUTH401_1)와 403은 포함하지 않습니다.
const sessionExpiredCodes = {'AUTH401_2', 'AUTH401_3', 'AUTH401_4'};

/// MovieLog 오류 응답의 code를 꺼냅니다. 네트워크 실패처럼 응답이 없으면 null입니다.
String? apiErrorCode(DioException error) {
  final data = error.response?.data;
  if (data is! Map) return null;
  final code = data['code'];
  return code is String ? code : null;
}
