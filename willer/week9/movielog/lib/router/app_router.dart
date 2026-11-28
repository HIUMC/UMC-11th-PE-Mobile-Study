import 'package:flutter/material.dart'; // GlobalKey, NavigatorState 사용 가능
import 'package:go_router/go_router.dart'; // GoRouter, GoRoute, StatefulShellRoute 사용 가능
import 'package:provider/provider.dart'; // ChangeNotifierProvider, context.read 사용 가능

import '../core/session/session_guard.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/favorite_api_service.dart';
import '../data/services/member_api_service.dart';
import '../data/services/rating_api_service.dart';
import '../data/services/sign_up_service.dart';
import '../data/services/tmdb_movie_service.dart';
import '../edit_profile_screen.dart';
import '../favorites_screen.dart';
import '../home_screen.dart'; // router 폴더 안이라 ../로 lib까지 한 칸 올라가서 찾음
import '../login_screen.dart';
import '../main_screen.dart';
import '../movie_detail_loader.dart';
import '../movie_list_screen.dart';
import '../movie_search_screen.dart';
import '../my_ratings_screen.dart';
import '../profile_screen.dart';
import '../signup_screen.dart';
import '../start_screen.dart';
import '../view_models/auth_view_model.dart';
import '../view_models/edit_profile_view_model.dart';
import '../view_models/favorite_detail_view_model.dart';
import '../view_models/favorites_view_model.dart';
import '../view_models/movie_home_view_model.dart';
import '../view_models/movie_list_view_model.dart';
import '../view_models/my_ratings_view_model.dart';
import '../view_models/paged_movies_view_model.dart';
import '../view_models/signup_view_model.dart';
import '../widgets/movielog_button.dart';

String? authRedirect(AuthStatus status, String location) { // 인증 상태만 보고 갈 곳을 정함. 비동기 작업은 하지 않음
  const publicPaths = {'/login', '/register'}; // 로그인 없이 볼 수 있는 화면
  final atStart = location == '/start';
  final atPublic = publicPaths.contains(location);

  return switch (status) {
    AuthStatus.initializing ||
    AuthStatus.retryRequired => atStart ? null : '/start', // 토큰 확인 중이거나 실패면 스플래시 유지
    AuthStatus.signedOut ||
    AuthStatus.authenticating => atPublic ? null : '/login', // 로그아웃이거나 로그인 요청 중이면 공개 화면만
    AuthStatus.signedIn => (atStart || atPublic) ? '/home' : null, // 로그인됨이면 스플래시, 로그인, 회원가입은 홈으로
  };
}

class AppRouter { // 앱의 주소록. 어떤 주소일 때 어떤 화면을 보여줄지 한곳에 모아둠. 화면이 늘면 여기 routes에 추가
  AppRouter._(); // private 생성자. 외부에서 AppRouter()로 객체 못 만들게 막음. 라우터를 담는 상자일 뿐이라 객체가 필요 없음

  static final rootNavigatorKey = GlobalKey<NavigatorState>(); // 앱 전체 Navigator를 가리키는 키. 한 번만 만듦

  static GoRouter createRouter(AuthViewModel authViewModel) { // redirect가 AuthViewModel을 봐야 해서 인스턴스를 받아 만듦
    return GoRouter(
      initialLocation: '/start', // 앱을 켜면 스플래시에서 토큰부터 확인
      navigatorKey: rootNavigatorKey, // GoRouter가 쓸 root Navigator로 등록
      refreshListenable: authViewModel, // 인증 상태가 바뀌면 redirect를 다시 실행. 없으면 이동할 때만 검사함
      redirect: (context, state) => authRedirect(authViewModel.status, state.uri.path),
      routes: [ // 사용할 Route 목록
        GoRoute(
          path: '/start', // 스플래시. 확인 중이면 인디케이터, 실패면 재시도 버튼
          builder: (context, state) {
            final auth = context.watch<AuthViewModel>();
            return StartScreen(
              message: auth.message,
              onRetry: auth.status == AuthStatus.retryRequired ? auth.restoreSession : null,
            );
          },
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register', // 경로 이름은 /register, 화면은 SignUpScreen 사용
          builder: (context, state) => ChangeNotifierProvider<SignUpViewModel>( // 회원가입 화면 전용 ViewModel. 화면이 사라지면 dispose까지 해줌
            create: (context) => SignUpViewModel(
              context.read<SignUpService>(), // 앱 맨 위에 올려둔 공용 Service를 꺼냄
            ),
            child: const SignUpScreen(),
          ),
        ),
        StatefulShellRoute.indexedStack( // 탭마다 Navigator를 따로 두고, 안 보이는 탭도 살려둠. 탭을 바꿔도 화면과 ViewModel이 유지됨
          builder: (context, state, navigationShell) { // child 대신 navigationShell을 받음. 탭 전부와 현재 탭 정보를 들고 있음
            return MainScreen(navigationShell: navigationShell);
          },
          branches: [ // 탭 하나당 Branch 하나. 순서가 NavigationBar의 index 0, 1, 2
            StatefulShellBranch( // 홈 탭
              routes: [
                GoRoute(
                  path: '/home',
                  builder: (context, state) => ChangeNotifierProvider<MovieHomeViewModel>( // 홈 화면 전용 ViewModel을 만들어 아래로 내려줌. 화면이 사라지면 dispose까지 해줌
                    create: (context) => MovieHomeViewModel(
                      context.read<TmdbMovieService>(), // 앱 맨 위 MultiProvider에 올려둔 공용 Service를 꺼냄
                    )..loadPopular(), // ..는 loadPopular를 부르고 ViewModel 자신을 돌려줌. create는 한 번만 실행돼서 요청도 한 번
                    child: const HomeScreen(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch( // 영화 탭
              routes: [
                GoRoute(
                  path: '/movies',
                  builder: (context, state) => MultiProvider( // 영화 목록 전용 ViewModel 두 개. 홈과 따로 만들어서 상태가 섞이지 않음
                    providers: [
                      ChangeNotifierProvider<MovieListViewModel>( // 장르 Chip 목록과 선택 장르
                        create: (context) => MovieListViewModel(
                          context.read<TmdbMovieService>(), // 홈과 같은 공용 Service를 씀
                        )..loadGenres(),
                      ),
                      ChangeNotifierProvider<PagedMoviesViewModel>( // 영화 page. 첫 page만 불러오고 나머지는 더 보기로
                        create: (context) => PagedMoviesViewModel(
                          tmdbApi: context.read<TmdbMovieService>(),
                        )..loadInitial(),
                      ),
                    ],
                    child: const MovieListScreen(),
                  ),
                  routes: [
                    GoRoute(
                      path: 'search', // 최종 경로는 /movies/search. 아래 /movies/:movieId보다 먼저 확인돼서 search가 영화 ID로 해석되지 않음
                      parentNavigatorKey: rootNavigatorKey, // 하단 탭을 가림
                      builder: (context, state) => ChangeNotifierProvider<PagedMoviesViewModel>( // 영화 목록과 별도의 인스턴스
                        create: (context) => PagedMoviesViewModel(
                          tmdbApi: context.read<TmdbMovieService>(),
                        ),
                        child: MovieSearchScreen(
                          onOpenMovie: (movie) async {
                            await context.push('/movies/${movie.id}', extra: movie);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch( // 마이 탭
              routes: [
                GoRoute(
                  path: '/my',
                  builder: (context, state) => const ProfileScreen(), // 마이페이지 Figma가 프로필 화면과 같은 구성이라 그대로 재사용
                  routes: [ // /my 아래 자식 화면
                    GoRoute(
                      path: 'ratings', // 앞에 /가 없어서 부모 경로에 붙음. 최종 경로는 /my/ratings
                      parentNavigatorKey: rootNavigatorKey, // 탭 Navigator가 아니라 root Navigator 위에 띄워서 하단 탭을 가림
                      builder: (context, state) => ChangeNotifierProvider<MyRatingsViewModel>( // 평점 화면 전용 ViewModel
                        create: (context) => MyRatingsViewModel(
                          context.read<RatingApiService>(),
                          context.read<TmdbMovieService>(), // 평점의 movieId로 영화 정보를 가져올 때 씀
                          context.read<AuthViewModel>(), // memberId 대신 이번 로그인의 세션 평점 목록을 씀
                        )..load(),
                        child: const MyRatingsScreen(),
                      ),
                    ),
                    GoRoute(
                      path: 'favorites', // 최종 경로는 /my/favorites
                      parentNavigatorKey: rootNavigatorKey, // 하단 탭을 가림
                      builder: (context, state) {
                        final auth = context.watch<AuthViewModel>(); // 계정이 바뀌면 다시 build해서 key를 새로 계산
                        final member = auth.member;
                        final guard = context.read<SessionGuard>();
                        if (member == null) { // 내 정보가 아직 없으면 로딩이나 재시도
                          return Scaffold(
                            appBar: AppBar(centerTitle: true, title: const Text('내 즐겨찾기')),
                            body: Center(
                              child: auth.memberStatus == MemberLoadStatus.error
                                  ? MovieLogButton(label: '내 정보 다시 조회', onPressed: () => auth.loadMember(force: true))
                                  : const CircularProgressIndicator(),
                            ),
                          );
                        }
                        if (guard.accountId != member.email) { // 세션 연결이 끝날 때까지 기다림
                          return const Scaffold(body: Center(child: CircularProgressIndicator()));
                        }
                        return ChangeNotifierProvider<FavoritesViewModel>(
                          key: ValueKey('${member.email}:${guard.generation}'), // 계정이나 세션이 바뀌면 이전 사용자의 ViewModel을 버리고 새로 만듦
                          create: (context) => FavoritesViewModel(
                            favoriteApi: context.read<FavoriteApiService>(),
                            tmdbApi: context.read<TmdbMovieService>(),
                            sessionGuard: guard,
                            accountId: member.email, // memberId 대신 화면 쪽 세션 구분에만 씀. API는 JWT로 사용자를 구분
                            auth: auth,
                          ),
                          child: FavoritesScreen(
                            onOpenMovie: (movie) async {
                              await context.push('/movies/${movie.id}', extra: movie); // 상세에서 돌아올 때까지 기다림
                            },
                          ),
                        );
                      },
                    ),
                    GoRoute(
                      path: 'profile/edit', // 최종 경로는 /my/profile/edit
                      parentNavigatorKey: rootNavigatorKey, // 하단 탭을 가림
                      builder: (context, state) {
                        final auth = context.watch<AuthViewModel>();
                        if (auth.member == null) { // 내 정보가 아직 없으면 수정 화면 대신 로딩이나 재시도
                          return Scaffold(
                            appBar: AppBar(centerTitle: true, title: const Text('프로필 수정')),
                            body: Center(
                              child: auth.memberStatus == MemberLoadStatus.error
                                  ? MovieLogButton(label: '다시 시도', onPressed: () => auth.loadMember(force: true))
                                  : const CircularProgressIndicator(),
                            ),
                          );
                        }
                        return ChangeNotifierProvider<EditProfileViewModel>( // 수정 화면에서만 쓰는 ViewModel
                          create: (context) => EditProfileViewModel(context.read<MemberApiService>(), auth),
                          child: const EditProfileScreen(),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/movies/:movieId', // :movieId는 빈칸. /movies/1처럼 실제 값이 채워져서 들어옴. Figma 상세에 하단바가 없어서 Shell 밖에 둠
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['movieId'] ?? ''); // 주소의 빈칸 값. 숫자가 아니면 null
            if (id == null || id < 1) {
              return const Scaffold(body: Center(child: Text('영화 ID가 올바르지 않습니다.')));
            }
            final extra = state.extra; // push할 때 넘긴 영화. 주소로만 들어오면 null
            final auth = context.watch<AuthViewModel>();
            final member = auth.member;
            final guard = context.read<SessionGuard>();
            if (member == null || guard.accountId != member.email) { // 내 정보가 준비되고 현재 세션과 일치할 때까지 로딩
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            return ChangeNotifierProvider<FavoriteDetailViewModel>( // 북마크 상태. 영화 정보와 따로 두어서 Loader가 기다리는 동안에도 만들 수 있음
              key: ValueKey('${member.email}:${guard.generation}'), // 계정이나 세션이 바뀌면 새 ViewModel
              create: (context) => FavoriteDetailViewModel(
                movieId: id, // 즐겨찾기 경로에 쓰는 TMDB 영화 id
                favoriteApi: context.read<FavoriteApiService>(),
                sessionGuard: guard,
                accountId: member.email,
                auth: auth,
              )..load(), // create는 한 번만 실행돼서 여부 조회도 한 번. build에서는 조회하지 않음
              child: MovieDetailLoader(
                movieId: id,
                initialMovie: extra is TmdbMovieDto && extra.id == id ? extra : null, // 주소와 다른 영화가 넘어오면 버리고 다시 불러옴
              ),
            );
          },
        ),
      ],
    );
  }
}
