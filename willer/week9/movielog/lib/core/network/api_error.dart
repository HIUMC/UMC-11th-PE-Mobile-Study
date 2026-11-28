import 'package:dio/dio.dart';

String? apiErrorCode(DioException error) { // 실패 응답 body의 code. 서버 응답이 없거나 JSON이 아니면 null
  final data = error.response?.data;
  if (data is! Map<String, dynamic>) return null;
  final code = data['code'];
  return code is String ? code : null;
}

String? apiErrorMessage(DioException error) { // 실패 응답 body의 message. 사용자에게 그대로 보여줄 수 있는 문장
  final data = error.response?.data;
  if (data is! Map<String, dynamic>) return null;
  final message = data['message'];
  return message is String ? message : null;
}

bool isSessionExpiredCode(String? code) => // 보호 요청에서 토큰이 없거나, 무효거나, 만료된 경우만. 로그인 실패 AUTH401_1은 제외
    code == 'AUTH401_2' || code == 'AUTH401_3' || code == 'AUTH401_4';
