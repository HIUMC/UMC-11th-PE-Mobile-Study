class SessionGuard { // 지금 도착한 응답이 현재 로그인 세션의 것인지 판정
  int _generation = 0; // 세션 번호. 세션이 바뀔 때마다 올라감
  String? _accountId; // 현재 계정 email. 로그아웃 상태면 null

  int get generation => _generation;
  String? get accountId => _accountId;

  int startSession(String accountId) { // 검증된 새 세션을 시작할 때만 호출. 화면이나 build에서는 부르지 않음
    _accountId = accountId;
    return ++_generation; // 같은 계정이라도 다시 로그인하면 새 세션
  }

  void invalidate() { // 로그아웃, 계정 전환 때 이전 세션의 응답을 전부 무효로 만듦
    _accountId = null;
    _generation++;
  }

  bool isCurrent(int generation, String accountId) => // 요청 시점의 번호와 계정이 둘 다 그대로일 때만 true
      _generation == generation && _accountId == accountId;
}
