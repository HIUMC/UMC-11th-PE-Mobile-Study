import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart'; // StatefulNavigationShell 사용 가능
import 'package:provider/provider.dart'; // context.read 사용 가능

import 'view_models/auth_view_model.dart';

class MainScreen extends StatefulWidget { // 탭 화면들을 담는 공통 액자. 어느 탭으로 들어와도 내 정보를 한 번 불러오려고 StatefulWidget
  const MainScreen({super.key, required this.navigationShell}); // 필수. StatefulShellRoute가 넘겨주는 탭 묶음

  final StatefulNavigationShell navigationShell; // 탭(Branch)들을 전부 들고 있는 위젯. 현재 탭 번호와 탭 이동 기능도 가짐

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  @override
  void initState() { // 탭을 바꿔도 MainScreen은 유지돼서 한 번만 실행됨. 다시 로그인하면 새로 만들어져 다시 실행
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { // 첫 build 도중 notifyListeners를 부르면 에러라 그린 뒤에 호출
      if (mounted) context.read<AuthViewModel>().loadMember();
    });
  }

  void _onDestinationSelected(int index) { // 탭을 눌렀을 때 실행. 앞의 _는 이 파일 밖에서 접근 불가
    widget.navigationShell.goBranch( // go 대신 goBranch. 주소가 아니라 몇 번째 탭인지로 이동. 그 탭이 마지막으로 있던 위치로 돌아감
      index,
      initialLocation: index == widget.navigationShell.currentIndex, // 지금 보고 있는 탭을 한 번 더 누르면 그 탭의 처음 위치로 초기화. 다른 탭이면 마지막 위치 유지
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell, // 탭마다 따로 살아 있는 화면들. 선택된 탭만 보이고 나머지는 숨겨진 채로 상태 유지
      bottomNavigationBar: NavigationBar( // Material 3 하단 탭 바. 예전 BottomNavigationBar는 Material 2 버전
        selectedIndex: widget.navigationShell.currentIndex, // 불이 켜질 탭. 주소를 직접 계산하지 않아도 navigationShell이 알고 있음
        onDestinationSelected: _onDestinationSelected, // 괄호 없이 함수 자체를 넘김
        destinations: const [ // 탭 목록. 순서가 index 0, 1, 2이고 router의 branches 순서와 같아야 함
          NavigationDestination(
            icon: Icon(Icons.home_outlined), // 선택 안 됐을 때 아이콘
            selectedIcon: Icon(Icons.home), // 선택됐을 때 아이콘. 속이 채워진 버전
            label: '홈',
          ),
          NavigationDestination(
            icon: Icon(Icons.movie_outlined),
            selectedIcon: Icon(Icons.movie),
            label: '영화',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: '마이',
          ),
        ],
      ),
    );
  }
}
