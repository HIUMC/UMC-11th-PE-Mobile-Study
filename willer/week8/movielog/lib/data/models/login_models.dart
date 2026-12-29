class LoginRequest { // 로그인 요청 body
  const LoginRequest({required this.email, required this.password});
  final String email;
  final String password;

  Map<String, dynamic> toJson() => {
        'email': email.trim(),
        'password': password, // 공백도 비밀번호의 일부라 trim하지 않음
      };
}

class LoginResult { // 로그인 성공 응답의 result. memberId는 없음
  const LoginResult({required this.nickname, required this.accessToken});
  final String nickname;
  final String accessToken; // 보호 요청의 Authorization 헤더에 실을 JWT

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return LoginResult(
      nickname: json['nickname'] as String,
      accessToken: json['accessToken'] as String,
    );
  }
}
