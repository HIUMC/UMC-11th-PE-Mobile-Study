import 'package:dio/dio.dart';

import 'package:movielog/data/tmdb/tmdb_dto.dart';

/// TMDB API 호출만 담당합니다. 화면 상태는 ViewModel이 관리합니다.
///
/// 실패하면 [DioException]이 그대로 올라갑니다.
class TmdbMovieService {
  TmdbMovieService(this._dio);

  final Dio _dio;

  /// 장르 목록은 거의 바뀌지 않으므로 한 번 받은 결과를 재사용합니다.
  /// 실패하면 캐시를 비워 다음 호출 때 다시 요청합니다.
  Future<List<TmdbGenreDto>>? _genres;

  Future<List<TmdbGenreDto>> fetchGenres() {
    return _genres ??= _requestGenres().onError((error, stackTrace) {
      _genres = null;
      Error.throwWithStackTrace(error!, stackTrace);
    });
  }

  Future<List<TmdbGenreDto>> _requestGenres() async {
    final response = await _dio.get<Map<String, dynamic>>('/genre/movie/list');
    return [
      for (final item in response.data?['genres'] as List? ?? const [])
        TmdbGenreDto.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<TmdbPage<TmdbMovieDto>> fetchPopular({int page = 1}) {
    return _getMoviePage('/movie/popular', {'page': page});
  }

  /// [genreId]가 null이면 전체 장르의 인기순 목록을 받습니다.
  Future<TmdbPage<TmdbMovieDto>> discoverMovies({int? genreId, int page = 1}) {
    return _getMoviePage('/discover/movie', {
      'page': page,
      'include_adult': false,
      'sort_by': 'popularity.desc',
      'with_genres': ?genreId,
    });
  }

  /// 검색어가 비어 있으면 호출하지 않습니다. 화면에서 먼저 막습니다.
  Future<TmdbPage<TmdbMovieDto>> searchMovies({
    required String query,
    int page = 1,
  }) {
    return _getMoviePage('/search/movie', {
      'query': query,
      'page': page,
      'include_adult': false,
    });
  }

  Future<TmdbPage<TmdbMovieDto>> _getMoviePage(
    String path,
    Map<String, dynamic> query,
  ) async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: query,
    );
    return TmdbPage.fromJson(response.data ?? const {}, TmdbMovieDto.fromJson);
  }

  Future<TmdbMovieDto> fetchMovieDetail(int movieId) async {
    final response = await _dio.get(
      '/movie/$movieId',
      queryParameters: {'language': 'ko-KR'},
    );
    return TmdbMovieDto.fromJson(response.data as Map<String, dynamic>);
  }

  /// TMDB에 없는 영화(404)면 null을 돌려줍니다. 그 밖의 실패는 그대로 올립니다.
  Future<TmdbMovieDto?> findMovieById(int movieId) async {
    try {
      return await fetchMovieDetail(movieId);
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  void dispose() => _dio.close();
}
