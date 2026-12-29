import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/core/network/auth_interceptor.dart';
import 'package:movielog/core/network/movie_log_client.dart';
import 'package:movielog/core/network/tmdb_client.dart';
import 'package:movielog/core/session/auth_session_bridge.dart';
import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/core/storage/session_storage.dart';
import 'package:movielog/data/services/auth_service.dart';
import 'package:movielog/data/services/favorite_api_service.dart';
import 'package:movielog/data/services/rating_api_service.dart';
import 'package:movielog/data/services/sign_up_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/router/app_router.dart';
import 'package:movielog/theme/app_theme.dart';
import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/view_models/learning_member_session.dart';

class MovieLogApp extends StatefulWidget {
  const MovieLogApp({
    super.key,
    this.storage = const SessionStorage(),
    this.httpClientAdapter,
  });

  final SessionStorage storage;

  /// 테스트에서 서버 응답을 바꿔 끼울 때만 사용합니다. null이면 실제 서버로 요청합니다.
  final HttpClientAdapter? httpClientAdapter;

  @override
  State<MovieLogApp> createState() => _MovieLogAppState();
}

class _MovieLogAppState extends State<MovieLogApp> {
  // build가 다시 실행돼도 세션과 Client가 유지되도록 State에서 한 번만 만듭니다.
  late final AuthViewModel _auth;
  late final LearningMemberSession _memberSession;
  late final GoRouter _router;

  // TMDB 토큰, 공개 요청, JWT 보호 요청은 Client를 나눠 서로의 인증 정보가 섞이지 않게 합니다.
  late final Dio _tmdbClient;
  late final Dio _publicClient;
  late final Dio _authClient;

  @override
  void initState() {
    super.initState();
    _auth = AuthViewModel(widget.storage);
    _memberSession = LearningMemberSession(widget.storage);

    _tmdbClient = createTmdbClient();
    _publicClient = createMovieLogClient();
    _authClient = createAuthClient(
      AuthInterceptor(
        readSession: () => _auth.session,
        onSessionExpired: _auth.handleSessionExpired,
      ),
    );
    if (widget.httpClientAdapter case final adapter?) {
      for (final client in [_tmdbClient, _publicClient, _authClient]) {
        client.httpClientAdapter = adapter;
      }
    }

    _auth.service = AuthService(
      publicClient: _publicClient,
      authClient: _authClient,
    );
    _router = createAppRouter(_auth);
    _restore();
  }

  Future<void> _restore() async {
    await _memberSession.restore();
    if (mounted) await _auth.restore();
  }

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    for (final client in [_tmdbClient, _publicClient, _authClient]) {
      client.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthViewModel>.value(value: _auth),
        Provider<AuthSessionBridge>(
          lazy: false, // 첫 화면부터 세션 변화를 놓치지 않게 바로 연결합니다.
          create: (_) => AuthSessionBridge(
            authSignals: _auth,
            sessionVersion: () => _auth.sessionVersion,
            verifiedEmail: () => _auth.status == AuthStatus.signedIn
                ? _auth.member?.email
                : null,
          ),
          dispose: (_, bridge) => bridge.dispose(),
        ),
        Provider<SessionGuard>(
          create: (context) => context.read<AuthSessionBridge>().guard,
        ),
        Provider<LearningMemberSession>.value(value: _memberSession),
        Provider<TmdbMovieService>(
          create: (_) => TmdbMovieService(_tmdbClient),
        ),
        Provider<SignUpService>(create: (_) => SignUpService(_publicClient)),
        Provider<RatingApiService>(
          create: (_) => RatingApiService(_authClient),
        ),
        Provider<FavoriteApiService>(
          create: (_) => FavoriteApiService(_authClient),
        ),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'MovieLog',
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
