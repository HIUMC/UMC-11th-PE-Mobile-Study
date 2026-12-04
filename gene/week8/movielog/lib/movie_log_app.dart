import 'package:flutter/material.dart';
import 'package:movielog/core/network/movie_log_client.dart';
import 'package:movielog/view_models/learning_member_session.dart';
import 'package:provider/provider.dart';

import 'package:movielog/core/network/tmdb_client.dart';
import 'package:movielog/router/app_router.dart';
import 'package:movielog/data/services/sign_up_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/theme/app_theme.dart';

class MovieLogApp extends StatelessWidget {
  const MovieLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    final movieLogClient = createMovieLogClient();

    return MultiProvider(
      providers: [
        Provider<TmdbMovieService>(
          create: (_) => TmdbMovieService(createTmdbClient()),
        ),
        Provider<MemberCheckService>(
          create: (_) => MemberCheckService(movieLogClient),
        ),
        Provider<RatingApiService>(
          create: (_) => RatingApiService(movieLogClient),
        ),
        ChangeNotifierProvider<LearningMemberSession>(
  create: (_) => LearningMemberSession(),
),
Provider<SignUpService>(
  create: (_) => SignUpService(movieLogClient),
),

// 회원가입 성공 콜백은 SignUpViewModel.createdMemberId를 위 세션에 저장합니다.
// 6주차 /my/ratings Route의 sampleMemberId만 실제 학습용 회원 ID로 교체합니다.
// rootNavigatorKey / parentNavigatorKey는 6주차에서 설정한 그대로 유지합니다.
GoRoute(
  path: 'ratings', // /my Route 아래의 자식, root Navigator에 표시
  parentNavigatorKey: AppRouter.rootNavigatorKey,
  builder: (context, state) {
    final id = context.read<LearningMemberSession>().memberId;
    if (id == null) {
      return Scaffold(
        appBar: AppBar(centerTitle: true, title: const Text('내가 등록한 평점')),
        body: const Center(child: Text('학습용 회원가입이 필요합니다.')),
      );
    }
    return ChangeNotifierProvider<MyRatingsViewModel>(
      create: (context) => MyRatingsViewModel(
        context.read<RatingApiService>(),
        context.read<TmdbMovieService>(),
        id,
      )..load(),
      child: const MyRatingsScreen(),
    );
  },
),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'MovieLog',
        theme: AppTheme.light,
        routerConfig: AppRouter.router,
      ),
    );
  }
}


