import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

mixin SafeNotify on ChangeNotifier { // ChangeNotifier를 상속한 클래스에만 붙일 수 있음. dispose 뒤 알림 오류를 막음
  bool _disposed = false;
  bool get isDisposed => _disposed;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void notifyIfAlive() { // notifyListeners 대신 씀. 화면이 사라진 뒤 도착한 응답이면 알리지 않음
    if (!_disposed) notifyListeners();
  }
}
