import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/movie_log_app.dart';
import 'package:movielog/screens/login_screen.dart';
import 'package:movielog/widgets/app_bottom_nav_bar.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'support/fake_server.dart';

/// 실제 Router·Provider·Interceptor를 그대로 쓰고 서버 응답만 바꿔 흐름을 확인합니다.
void main() {
  late FakeServer server;
  late FakeSessionStorage storage;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    dotenv.loadFromString(envString: 'TMDB_ACCESS_TOKEN=tmdb-test');
    server = FakeServer();
    storage = FakeSessionStorage();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MovieLogApp(storage: storage, httpClientAdapter: server),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder tab(String label) => find.descendant(
    of: find.byType(AppBottomNavBar),
    matching: find.text(label),
  );

  Future<void> login(WidgetTester tester, String email) async {
    await tester.enterText(find.byType(TextField).first, email);
    await tester.enterText(find.byType(TextField).last, 'pw');
    await tester.pump();
    await tap(tester, find.widgetWithText(ElevatedButton, '로그인'));
  }

  testWidgets('내 즐겨찾기 → 상세 해제 → 뒤로가기 갱신, 계정 전환', (tester) async {
    server.favorites['a@a.com'] = [550, 551];
    await pumpApp(tester);
    expect(find.byType(LoginScreen), findsOneWidget);

    await login(tester, 'a@a.com');
    await tap(tester, tab('마이'));
    expect(find.text('닉네임-a@a.com'), findsOneWidget);
    await tap(tester, find.text('내 즐겨찾기'));
    expect(find.text('영화 550'), findsOneWidget);
    expect(find.text('영화 551'), findsOneWidget);
    expect(find.byType(AppBottomNavBar), findsNothing);

    await tap(tester, find.text('영화 550'));
    await tester.tap(find.byTooltip('즐겨찾기 해제'));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(find.text('즐겨찾기에서 삭제했습니다.'), findsOneWidget);
    expect(find.byTooltip('즐겨찾기 추가'), findsOneWidget);

    await tap(tester, find.byIcon(Icons.arrow_back));
    expect(find.text('영화 550'), findsNothing);
    expect(find.text('영화 551'), findsOneWidget);

    await tap(tester, find.byIcon(Icons.arrow_back));
    await tap(tester, find.text('로그아웃'));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(storage.token, isNull);

    await login(tester, 'b@b.com');
    await tap(tester, tab('마이'));
    await tap(tester, find.text('내 즐겨찾기'));
    expect(find.text('영화 551'), findsNothing);
    expect(find.text('아직 즐겨찾기한 영화가 없습니다.'), findsOneWidget);
  });

  testWidgets('영화 정보 한 건 실패는 그 카드만 재조회하고, 전체 오류와 구분한다', (tester) async {
    storage.token = 'token-a@a.com';
    server
      ..favorites['a@a.com'] = [550, 551]
      ..brokenMovieIds.add(551);
    await pumpApp(tester);
    await tap(tester, tab('마이'));
    await tap(tester, find.text('내 즐겨찾기'));

    expect(find.text('영화 550'), findsOneWidget);
    expect(find.text('영화 #551'), findsOneWidget);

    server.brokenMovieIds.clear();
    await tap(tester, find.text('정보 재조회'));
    expect(find.text('영화 551'), findsOneWidget);
    expect(server.countOf('GET', '/v8/favorites'), 1);

    await tap(tester, find.byIcon(Icons.arrow_back));
    server.intercept = (options) => options.uri.path == '/v8/favorites'
        ? FakeServer.error(403, 'COMMON403')
        : null;
    await tap(tester, find.text('내 즐겨찾기'));
    expect(find.text('내 즐겨찾기 목록을 불러오지 못했습니다.'), findsOneWidget);
    expect(storage.token, isNotNull, reason: '403은 로그아웃하지 않습니다.');
  });

  testWidgets('상세를 보던 중 토큰이 만료되면 한 번만 정리하고 로그인으로 이동한다', (tester) async {
    storage.token = 'token-a@a.com';
    await pumpApp(tester);
    await tap(tester, tab('영화'));
    await tap(tester, find.text('영화 1001'));

    server.intercept = (options) => options.uri.path.startsWith('/v8/')
        ? FakeServer.error(401, 'AUTH401_4')
        : null;
    await tap(tester, find.byTooltip('즐겨찾기 추가'));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.textContaining('만료되었습니다'), findsOneWidget);
    expect(find.textContaining('즐겨찾기에'), findsNothing);
    expect(storage.deleteCount, 1);
  });

  testWidgets('더 보기 실패 후 같은 page를 재시도하고 끝 상태를 보여준다', (tester) async {
    storage.token = 'token-a@a.com';
    await pumpApp(tester);
    await tap(tester, tab('영화'));

    server.intercept = (options) => options.uri.path.endsWith('/discover/movie')
        ? FakeServer.json(500, {})
        : null;
    await tap(tester, find.text('더 보기'));
    expect(find.text('영화 1001'), findsOneWidget);
    expect(find.text('다음 페이지를 불러오지 못했습니다.'), findsOneWidget);

    server.intercept = null;
    await tap(tester, find.text('다음 페이지 다시 시도'));
    expect(server.requests.last.queryParameters['page'], 2);
    expect(find.text('영화 1002'), findsOneWidget);
    expect(find.text('영화 1003'), findsOneWidget);
    expect(find.text('더 이상 조회할 페이지가 없습니다.'), findsOneWidget);

    await tap(tester, find.text('액션'));
    final request = server.requests.last;
    expect(request.queryParameters['with_genres'], 28);
    expect(request.queryParameters['page'], 1);
    expect(find.text('영화 1003'), findsNothing);
  });

  testWidgets('검색은 제출할 때만 요청하고 결과에서 상세로 이동한다', (tester) async {
    storage.token = 'token-a@a.com';
    await pumpApp(tester);
    await tap(tester, tab('영화'));
    await tap(tester, find.byTooltip('영화 검색'));
    expect(find.byType(AppBottomNavBar), findsNothing);
    expect(find.text('보고 싶은 영화를 검색해 보세요.'), findsOneWidget);

    Future<void> search(String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump(const Duration(seconds: 1));
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    await search('   ');
    expect(find.text('검색어를 입력해 주세요.'), findsOneWidget);
    expect(server.countOf('GET', '/3/search/movie'), 0);

    await search('없는영화');
    expect(find.textContaining('검색 결과가 없습니다.'), findsOneWidget);

    server.intercept = (options) => options.uri.path.endsWith('/search/movie')
        ? FakeServer.json(500, {})
        : null;
    await tap(tester, find.byType(TextField));
    await search('파이트');
    expect(find.text('검색 결과를 불러오지 못했습니다.'), findsOneWidget);

    server.intercept = null;
    await tap(tester, find.text('다시 시도'));
    expect(server.requests.last.queryParameters['query'], '파이트');
    expect(server.countOf('GET', '/3/search/movie'), 3);

    await tap(tester, find.text('영화 550'));
    expect(find.text('평점 남기기'), findsOneWidget);
    expect(find.byTooltip('즐겨찾기 추가'), findsOneWidget);
  });

  testWidgets('TMDB 요청에는 MovieLog JWT가 섞이지 않는다', (tester) async {
    storage.token = 'token-a@a.com';
    await pumpApp(tester);

    final tmdb = server.requests.where(
      (r) => r.uri.host == 'api.themoviedb.org',
    );
    expect(tmdb, isNotEmpty);
    expect(
      tmdb.every((r) => r.headers['Authorization'] == 'Bearer tmdb-test'),
      isTrue,
    );
  });
}
