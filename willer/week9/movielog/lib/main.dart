import 'package:flutter/material.dart'; //MaterialApp, Scaffold, Text, AppBar 사용 가능
import 'package:flutter_dotenv/flutter_dotenv.dart'; // .env 읽기
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // 토큰을 암호화해서 저장
import 'package:go_router/go_router.dart'; // GoRouter 사용 가능
import 'package:provider/provider.dart'; // MultiProvider, Provider 사용 가능

import 'core/network/movie_log_client.dart';
import 'core/network/tmdb_client.dart';
import 'core/session/auth_session_bridge.dart';
import 'core/session/session_guard.dart';
import 'core/storage/token_storage.dart';
import 'data/services/auth_api_service.dart';
import 'data/services/favorite_api_service.dart';
import 'data/services/member_api_service.dart';
import 'data/services/movie_record_api_service.dart';
import 'data/services/rating_api_service.dart';
import 'data/services/sign_up_service.dart';
import 'data/services/tmdb_movie_service.dart';
import 'router/app_router.dart'; // 화면 주소록. 첫 화면과 화면 이동을 여기서 관리
import 'theme/app_theme.dart';
import 'view_models/auth_view_model.dart';

Future<void> main() async { // .env를 기다려야 해서 async
  WidgetsFlutterBinding.ensureInitialized(); // runApp 전에 파일 읽기 같은 Flutter 기능을 쓰려면 먼저 엔진 준비
  await dotenv.load(fileName: '.env'); // 다 읽을 때까지 기다림. 안 기다리면 Token이 빈 값이라 401
  runApp(const MovieLogApp()); //MovieLogApp 위젯이 트리의 루트가 됨
}

class MovieLogApp extends StatelessWidget {  //StatelessWidget을 상속받음. 한 번 그려지면 바뀌지 않음
  const MovieLogApp({super.key});

  @override // 부모 클래스의 메서드를 덮어쓴다는 표시
  Widget build(BuildContext context) {
    final tokenStorage = SecureTokenStorage(const FlutterSecureStorage());
    final publicClient = createMovieLogClient(); // Interceptor 없음. 로그인, 회원가입, 중복 확인, 유저별 평점 조회
    final authClient = createAuthMovieLogClient(tokenStorage); // Interceptor 있음. 내 정보, 평점 쓰기, 즐겨찾기

    return MultiProvider( // 여러 화면이 같이 쓰는 객체를 앱 맨 위에 올려둠. 어느 Route에서든 찾을 수 있음
      providers: [
        Provider<TokenStorage>.value(value: tokenStorage),
        Provider<TmdbMovieService>( // 상태가 없는 Service라 일반 Provider
          create: (_) => TmdbMovieService(createTmdbClient()), // TMDB는 주소와 헤더가 달라서 Client를 합치지 않음. MovieLog 토큰도 붙지 않음
        ),
        Provider<AuthApiService>( // 로그인용
          create: (_) => AuthApiService(publicClient),
        ),
        Provider<SignUpService>( // 닉네임, 이메일 중복 확인과 회원가입용
          create: (_) => SignUpService(publicClient),
        ),
        Provider<MemberApiService>( // 내 정보 조회, 수정용
          create: (_) => MemberApiService(authClient),
        ),
        Provider<RatingApiService>( // 평점 조회는 공개, 등록, 수정, 삭제는 보호라 두 Client를 다 받음
          create: (_) => RatingApiService(publicClient, authClient),
        ),
        Provider<FavoriteApiService>( // 즐겨찾기 등록, 목록, 여부 조회, 해제. 전부 보호 요청
          create: (_) => FavoriteApiService(authClient),
        ),
        Provider<MovieRecordApiService>( // 평점과 즐겨찾기 함께 저장. 보호 요청
          create: (_) => MovieRecordApiService(authClient),
        ),
        ChangeNotifierProvider<AuthViewModel>( // Service가 다 등록된 뒤에 만들어서 주입받음
          create: (context) => AuthViewModel(
            context.read<AuthApiService>(),
            context.read<MemberApiService>(),
            context.read<TokenStorage>(),
          ),
        ),
        Provider<AuthSessionBridge>( // AuthViewModel의 세션 변화를 SessionGuard에 전달. AuthViewModel 다음에 등록해야 찾을 수 있음
          create: (context) {
            final auth = context.read<AuthViewModel>();
            return AuthSessionBridge(
              authSignals: auth,
              sessionVersion: () => auth.sessionVersion,
              verifiedEmail: () => auth.status == AuthStatus.signedIn ? auth.member?.email : null, // 내 정보까지 받아야 세션 시작
            );
          },
          dispose: (_, bridge) => bridge.dispose(),
          lazy: false, // 처음부터 만들어서 로그인, 로그아웃 변화를 놓치지 않음
        ),
        Provider<SessionGuard>( // 화면과 ViewModel은 판정 객체만 받음
          create: (context) => context.read<AuthSessionBridge>().guard,
        ),
      ],
      child: const _MovieLogRouterApp(),
    );
  }
}

class _MovieLogRouterApp extends StatefulWidget { // GoRouter를 한 번만 만들려고 따로 뺀 위젯
  const _MovieLogRouterApp();

  @override
  State<_MovieLogRouterApp> createState() => _MovieLogRouterAppState();
}

class _MovieLogRouterAppState extends State<_MovieLogRouterApp> {
  late final GoRouter _router; // build에서 만들면 다시 그릴 때마다 위치가 초기화돼서 필드로 보관

  @override
  void initState() {
    super.initState();
    final authViewModel = context.read<AuthViewModel>();
    _router = AppRouter.createRouter(authViewModel);
    WidgetsBinding.instance.addPostFrameCallback((_) { // 첫 build 이후 세션 복원 시작
      if (mounted) authViewModel.restoreSession();
    });
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router( // MaterialApp 대신 사용. 첫 화면과 화면 이동을 GoRouter가 관리
      debugShowCheckedModeBanner: false, // 오른쪽 위에 빨간 DEBUG 띠 숨김
      title: 'MovieLog', // 앱을 식별하는 제목. 화면에 직접 보이진 않음
      theme: AppTheme.light, // 앱 전체에 적용할 ThemeData
      routerConfig: _router,
    );
  }
}
