/// `/v8/members/me` 응답. memberId는 담기지 않습니다.
class MemberInfo {
  const MemberInfo({required this.email, required this.nickname});

  final String email;
  final String nickname;

  factory MemberInfo.fromJson(Map<String, dynamic> json) => MemberInfo(
    email: json['email'] as String,
    nickname: json['nickname'] as String,
  );
}
