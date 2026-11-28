import 'package:dio/dio.dart';

import '../models/member_info.dart';

class MemberApiService { // 내 정보 조회, 수정 담당. 보호 Client라 토큰이 자동으로 붙음
  MemberApiService(this._authDio);
  final Dio _authDio;

  Future<MemberInfo> fetchMe() async {
    final response = await _authDio.get('/v7/members/me'); // 주소에 누구인지가 없고 토큰이 알려줌
    return parseMemberInfo(response.data);
  }

  Future<MemberInfo> updateNickname(String nickname) async {
    final response = await _authDio.patch('/v7/members/me', data: {'nickname': nickname});
    return parseMemberInfo(response.data); // 수정된 최신 내 정보가 옴
  }
}
