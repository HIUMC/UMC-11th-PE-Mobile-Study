import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/data/movies.dart';
import 'package:movielog/screens/home_screen.dart';
import 'package:movielog/screens/movie_detail_screen.dart';
import 'package:movielog/screens/movie_list_screen.dart';
import 'package:movielog/screens/my_ratings_screen.dart';
import 'package:movielog/screens/my_screen.dart';
import 'package:movielog/data/services/sign_up_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/screens/signup_screen.dart';
import 'package:movielog/view_models/movie_home_view_model.dart';
import 'package:movielog/view_models/movie_list_view_model.dart';
import 'package:movielog/view_models/my_ratings_view_model.dart';
import 'package:movielog/view_models/sign_up_view_models.dart';

abstract final class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/signup',
    routes: [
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
        path: '/signup',
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) =>
              SignUpViewModel(context.read<MemberCheckService>()),
          child: const SignupScreen(),
        ),
      ),
      GoRoute(
        path: '/movies',
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) =>
              MovieListViewModel(context.read<TmdbMovieService>())
                ..loadInitial(),
          child: const MovieListScreen(),
        ),
        routes: [
          GoRoute(
            path: ':movieId',
            builder: (context, state) => MovieDetailScreen(
              movieId: state.pathParameters['movieId']!,
              // 목록에서 넘겨준 영화. 없으면(딥링크 등) 로컬 데이터에서 찾습니다.
              movie: state.extra is Movie ? state.extra as Movie : null,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/my',
        builder: (context, state) => const MyScreen(),
        routes: [
          GoRoute(
            path: 'ratings', // 최종 경로: /my/ratings
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => MyRatingsViewModel(
                context.read<RatingApiService>(),
                context.read<TmdbMovieService>(),
                sampleMemberId, // 6주차는 학습용 ID 1입니다.
              )..load(),
              child: const MyRatingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}
