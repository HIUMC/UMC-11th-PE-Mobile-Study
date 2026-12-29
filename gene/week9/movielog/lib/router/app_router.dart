import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/data/movies.dart';
import 'package:movielog/data/services/favorite_api_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';
import 'package:movielog/data/services/sign_up_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/screens/favorites_screen.dart';
import 'package:movielog/screens/home_screen.dart';
import 'package:movielog/screens/login_screen.dart';
import 'package:movielog/screens/movie_detail_screen.dart';
import 'package:movielog/screens/movie_list_screen.dart';
import 'package:movielog/screens/movie_search_screen.dart';
import 'package:movielog/screens/my_ratings_screen.dart';
import 'package:movielog/screens/my_screen.dart';
import 'package:movielog/screens/signup_screen.dart';
import 'package:movielog/theme/app_colors.dart';
import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/view_models/favorite_detail_view_model.dart';
import 'package:movielog/view_models/favorites_view_model.dart';
import 'package:movielog/view_models/learning_member_session.dart';
import 'package:movielog/view_models/movie_detail_view_model.dart';
import 'package:movielog/view_models/movie_home_view_model.dart';
import 'package:movielog/view_models/movie_list_view_model.dart';
import 'package:movielog/view_models/my_ratings_view_model.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';
import 'package:movielog/view_models/sign_up_view_models.dart';
import 'package:movielog/widgets/common_app_bar.dart';
import 'package:movielog/widgets/session_gate.dart';

/// 로그인 여부에 따라 화면을 나눕니다. 앱에서 한 번만 만듭니다.
GoRouter createAppRouter(AuthViewModel auth) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: auth.statusListenable,
    redirect: (context, state) {
      final location = state.matchedLocation;
      switch (auth.status) {
        case AuthStatus.checking:
          return location == '/splash' ? null : '/splash';
        case AuthStatus.signedOut:
          const publicLocations = {'/login', '/signup'};
          return publicLocations.contains(location) ? null : '/login';
        case AuthStatus.signedIn:
          const authLocations = {'/splash', '/login', '/signup'};
          return authLocations.contains(location) ? '/home' : null;
      }
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const Scaffold(
          backgroundColor: AppColors.background,
          body: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/signup',
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => SignUpViewModel(context.read<SignUpService>()),
          child: const SignupScreen(),
        ),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) =>
              MovieHomeViewModel(context.read<TmdbMovieService>())
                ..loadPopular(),
          child: const MovieHomeScreen(),
        ),
      ),
      GoRoute(
        path: '/movies',
        builder: (context, state) => MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (context) =>
                  MovieListViewModel(context.read<TmdbMovieService>()),
            ),
            ChangeNotifierProvider(
              create: (context) => PagedMoviesViewModel(
                tmdbApi: context.read<TmdbMovieService>(),
              ),
            ),
          ],
          child: const MovieListScreen(),
        ),
        routes: [
          // ':movieId'보다 먼저 두어야 'search'가 영화 ID로 해석되지 않습니다.
          GoRoute(
            path: 'search',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => PagedMoviesViewModel(
                tmdbApi: context.read<TmdbMovieService>(),
              ),
              child: MovieSearchScreen(
                onOpenMovie: (movie) =>
                    context.push('/movies/${movie.id}', extra: movie),
              ),
            ),
          ),
          GoRoute(
            path: ':movieId',
            parentNavigatorKey: rootNavigatorKey,
            builder: _buildMovieDetail,
          ),
        ],
      ),
      GoRoute(
        path: '/my',
        builder: (context, state) => const MyScreen(),
        routes: [
          GoRoute(
            path: 'ratings', // 최종 경로: /my/ratings
            parentNavigatorKey: rootNavigatorKey,
            builder: _buildMyRatings,
          ),
          GoRoute(
            path: 'favorites', // 최종 경로: /my/favorites
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => SessionGate(
              title: '내 즐겨찾기',
              builder: (context, sessionKey, accountId, guard) =>
                  ChangeNotifierProvider(
                    key: sessionKey,
                    create: (context) => FavoritesViewModel(
                      favoriteApi: context.read<FavoriteApiService>(),
                      tmdbApi: context.read<TmdbMovieService>(),
                      sessionGuard: guard,
                      accountId: accountId,
                    ),
                    child: FavoritesScreen(
                      onOpenMovie: (movie) =>
                          context.push('/movies/${movie.id}', extra: movie),
                    ),
                  ),
            ),
          ),
        ],
      ),
    ],
  );
}

Widget _buildMovieDetail(BuildContext context, GoRouterState state) {
  final rawId = state.pathParameters['movieId']!;
  final extra = state.extra;
  // 목록에서 넘겨준 TMDB 영화. 없으면(홈의 추천 영화 등) 로컬 예시 데이터에서 찾습니다.
  final movie = extra is Movie ? extra : findMovieById(rawId);
  final movieId = int.tryParse(rawId);
  // 숫자가 아닌 ID는 "영화를 찾을 수 없어요" 화면이 됩니다.
  if (movieId == null || movie == null) {
    return const MovieDetailScreen(movie: null);
  }

  return SessionGate(
    title: 'Cinema Archive',
    builder: (context, sessionKey, accountId, guard) => MultiProvider(
      key: sessionKey,
      providers: [
        // "평점 남기기"가 context.read<MovieDetailViewModel>()로 읽습니다.
        ChangeNotifierProvider(
          create: (context) =>
              MovieDetailViewModel(context.read<RatingApiService>(), movieId),
        ),
        ChangeNotifierProvider(
          create: (context) => FavoriteDetailViewModel(
            movieId: movieId,
            favoriteApi: context.read<FavoriteApiService>(),
            sessionGuard: guard,
            accountId: accountId,
          ),
        ),
      ],
      child: MovieDetailScreen(
        movie: movie,
        // 예시 영화의 ID는 TMDB ID가 아니라서 즐겨찾기에 등록하지 않습니다.
        canFavorite: extra is Movie,
      ),
    ),
  );
}

Widget _buildMyRatings(BuildContext context, GoRouterState state) {
  const title = '내가 등록한 평점';
  return SessionGate(
    title: title,
    builder: (context, sessionKey, accountId, guard) {
      // 평점 조회 API는 경로에 memberId가 필요한데, 회원가입 응답에만 담겨 옵니다.
      final memberId = context.read<LearningMemberSession>().memberIdOf(
        accountId,
      );
      if (memberId == null) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: CommonAppBar(
            title: title,
            centerTitle: true,
            onBack: () => context.pop(),
          ),
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                '이 기기에서 가입한 계정만 평점 목록을 볼 수 있습니다.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }
      return ChangeNotifierProvider(
        key: sessionKey,
        create: (context) => MyRatingsViewModel(
          context.read<RatingApiService>(),
          context.read<TmdbMovieService>(),
          memberId,
        )..load(),
        child: const MyRatingsScreen(),
      );
    },
  );
}
