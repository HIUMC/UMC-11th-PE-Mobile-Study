import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:movielog/core/storage/session_storage.dart';

/// 메모리에만 저장하는 테스트용 저장소
class FakeSessionStorage extends SessionStorage {
  FakeSessionStorage({this.token});

  String? token;
  int deleteCount = 0;
  Map<String, int> memberIds = {};

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String token) async => this.token = token;

  @override
  Future<void> deleteToken() async {
    deleteCount++;
    token = null;
  }

  @override
  Future<Map<String, int>> readMemberIds() async => {...memberIds};

  @override
  Future<void> writeMemberIds(Map<String, int> ids) async =>
      memberIds = {...ids};
}

/// v8 명세와 TMDB 응답 모양을 흉내 내는 가짜 서버. 토큰은 'token-{이메일}'입니다.
class FakeServer implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  /// 이메일 → 즐겨찾기한 movieId
  final Map<String, List<int>> favorites = {};

  /// 정보를 조회할 수 없는 TMDB 영화
  final Set<int> brokenMovieIds = {};

  /// 요청을 가로채 오류를 만들 때 사용합니다. null이면 정상 처리합니다.
  ResponseBody? Function(RequestOptions options)? intercept;

  int countOf(String method, String path) =>
      requests.where((r) => r.method == method && r.uri.path == path).length;

  static ResponseBody json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  static ResponseBody ok(Object? result, {int status = 200}) => json(status, {
    'isSuccess': true,
    'code': 'COMMON$status',
    'message': 'ok',
    'result': result,
  });

  static ResponseBody error(int status, String code) => json(status, {
    'isSuccess': false,
    'code': code,
    'message': code,
    'result': null,
  });

  static Map<String, Object?> movie(int id) => {
    'id': id,
    'title': '영화 $id',
    'overview': '',
    'poster_path': null,
    'release_date': '2024-01-01',
    'vote_average': 8.0,
    'vote_count': 10,
    'genre_ids': [28],
  };

  static Map<String, Object?> page(int page, int total, List<int> ids) => {
    'page': page,
    'total_pages': total,
    'results': [for (final id in ids) movie(id)],
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final intercepted = intercept?.call(options);
    if (intercepted != null) return intercepted;
    return options.uri.host == 'api.themoviedb.org'
        ? _tmdb(options)
        : _movieLog(options);
  }

  ResponseBody _tmdb(RequestOptions options) {
    final path = options.uri.path.replaceFirst('/3', '');
    final query = options.queryParameters;
    switch (path) {
      case '/genre/movie/list':
        return json(200, {
          'genres': [
            {'id': 28, 'name': '액션'},
          ],
        });
      case '/movie/popular':
        return json(200, page(1, 1, [1001, 1002]));
      case '/discover/movie':
        // page가 바뀌어도 앞 page의 마지막 영화가 한 번 더 내려옵니다.
        final p = query['page'] as int;
        return json(200, page(p, 2, p == 1 ? [1001, 1002] : [1002, 1003]));
      case '/search/movie':
        return json(
          200,
          query['query'] == '없는영화'
              ? page(1, 0, [])
              : page(query['page'] as int, 1, [550]),
        );
    }
    final id = int.parse(path.split('/').last);
    if (brokenMovieIds.contains(id)) return json(500, {});
    return json(200, {
      ...movie(id)..remove('genre_ids'),
      'genres': [
        {'id': 28, 'name': '액션'},
      ],
    });
  }

  ResponseBody _movieLog(RequestOptions options) {
    final path = options.uri.path;
    if (path == '/v8/auth/login') {
      final email = (options.data as Map)['email'] as String;
      return (options.data as Map)['password'] == 'wrong'
          ? error(401, 'AUTH401_1')
          : ok({'nickname': email, 'accessToken': 'token-$email'});
    }

    final authorization = options.headers['Authorization'] as String?;
    if (authorization == null) return error(401, 'AUTH401_2');
    final email = authorization.replaceFirst('Bearer token-', '');
    final mine = favorites.putIfAbsent(email, () => []);

    Map<String, Object?> favorite(int id) => {
      'favoriteId': id + 10000,
      'movieId': id,
      'createdAt': '2026-09-06T12:14:03.000Z',
    };

    if (path == '/v8/members/me') {
      return ok({
        'email': email,
        'nickname': '닉네임-$email',
        'createdAt': '2026-09-06T12:14:03.000Z',
      });
    }
    if (path == '/v8/favorites') {
      if (options.method == 'GET') return ok([...mine.map(favorite)]);
      final id = (options.data as Map)['movieId'] as int;
      if (mine.contains(id)) return error(409, 'FAVORITE409_1');
      mine.add(id);
      return ok(favorite(id), status: 201);
    }
    final id = int.parse(path.split('/').last);
    if (options.method == 'GET') return ok({'isFavorite': mine.contains(id)});
    return mine.remove(id) ? ok(null) : error(404, 'FAVORITE404_1');
  }

  @override
  void close({bool force = false}) {}
}
