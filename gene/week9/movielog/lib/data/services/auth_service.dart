import 'package:dio/dio.dart';

import 'package:movielog/data/models/common_response.dart';
import 'package:movielog/data/models/login_result.dart';
import 'package:movielog/data/models/member_info.dart';

class AuthService {
  AuthService({required this._publicClient, required this._authClient});

  final Dio _publicClient;
  final Dio _authClient;

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _publicClient.post(
      '/v8/auth/login',
      data: {'email': email.trim(), 'password': password},
    );
    final body = CommonResponse<LoginResult>.fromJson(
      response.data as Map<String, dynamic>,
      (value) => LoginResult.fromJson(value as Map<String, dynamic>),
    );
    return body.result!;
  }

  Future<MemberInfo> fetchMe() async {
    final response = await _authClient.get('/v8/members/me');
    final body = CommonResponse<MemberInfo>.fromJson(
      response.data as Map<String, dynamic>,
      (value) => MemberInfo.fromJson(value as Map<String, dynamic>),
    );
    return body.result!;
  }
}
