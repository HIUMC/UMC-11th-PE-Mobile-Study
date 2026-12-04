import 'dart:math';

import 'package:flutter/foundation.dart';

import 'package:movielog/core/utils/safe_notify.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/data/tmdb/tmdb_dto.dart';
import 'package:movielog/view_models/load_phase.dart';

/// 영화 목록(Discover)과 검색(Search)의 page 상태를 관리합니다.
/// 두 화면은 각각 별도의 인스턴스를 사용합니다.
class PagedMoviesViewModel extends ChangeNotifier with SafeNotify {
  PagedMoviesViewModel({required this.tmdbApi});

  /// TMDB가 조회를 허용하는 마지막 page
  static const maxTmdbPage = 500;

  final TmdbMovieService tmdbApi;

  LoadPhase phase = LoadPhase.idle;
  final List<TmdbMovieDto> movies = [];

  /// 다음에 요청할 page. 성공했을 때만 올라가고 실패하면 그대로입니다.
  int nextPage = 1;
  int totalPages = 1;
  bool isLoadingMore = false;
  bool get hasMore => nextPage <= totalPages;

  String? errorMessage; // 첫 조회 오류
  String? loadMoreError; // 기존 목록을 유지한 채 하단에 보여줄 오류

  /// 카드에 표시할 장르 이름. 가져오지 못해도 목록은 그대로 보여줍니다.
  Map<int, String> genreNames = const {};

  int _requestGeneration = 0;
  ({int? genreId, String query}) _condition = (genreId: null, query: '');

  /// 조건을 바꾸거나 새로고침할 때 이전 상태를 모두 비우고 1 page부터 다시 불러옵니다.
  Future<void> loadInitial({int? genreId, String query = ''}) async {
    if (isDisposed) return;
    final condition = _condition = (genreId: genreId, query: query.trim());
    final generation = ++_requestGeneration;
    phase = LoadPhase.loading;
    errorMessage = null;
    loadMoreError = null;
    isLoadingMore = false;
    movies.clear();
    nextPage = 1;
    totalPages = 1;
    notifyIfAlive();
    if (genreNames.isEmpty) _loadGenreNames();
    try {
      final page = await _fetchPage(1, condition);
      if (_isStale(generation)) return;
      _appendPage(page);
      phase = movies.isEmpty ? LoadPhase.empty : LoadPhase.ready;
    } catch (_) {
      if (_isStale(generation)) return;
      phase = LoadPhase.error;
      errorMessage = condition.query.isEmpty
          ? '영화 목록을 불러오지 못했습니다.'
          : '검색 결과를 불러오지 못했습니다.';
    } finally {
      if (!_isStale(generation)) notifyIfAlive();
    }
  }

  /// 실패해도 nextPage를 올리지 않아 같은 page를 다시 요청할 수 있습니다.
  Future<void> loadNextPage() async {
    if (isDisposed || isLoadingMore || !hasMore || phase != LoadPhase.ready) {
      return;
    }
    final generation = _requestGeneration;
    isLoadingMore = true;
    loadMoreError = null;
    notifyIfAlive();
    try {
      final page = await _fetchPage(nextPage, _condition);
      if (_isStale(generation)) return;
      _appendPage(page);
    } catch (_) {
      if (_isStale(generation)) return;
      loadMoreError = '다음 페이지를 불러오지 못했습니다.';
    } finally {
      if (!_isStale(generation)) {
        isLoadingMore = false;
        notifyIfAlive();
      }
    }
  }

  /// 요청한 뒤 조건이 바뀌었거나 화면이 사라졌으면 응답을 버립니다.
  bool _isStale(int generation) =>
      isDisposed || generation != _requestGeneration;

  Future<TmdbPage<TmdbMovieDto>> _fetchPage(
    int page,
    ({int? genreId, String query}) condition,
  ) async {
    final result = condition.query.isNotEmpty
        ? await tmdbApi.searchMovies(page: page, query: condition.query)
        : await tmdbApi.discoverMovies(page: page, genreId: condition.genreId);
    if (result.page != page || result.totalPages < 0) {
      throw const FormatException('TMDB page metadata is inconsistent.');
    }
    return result;
  }

  /// page가 바뀌어도 같은 영화가 다시 올 수 있어 이미 가진 movieId는 제외합니다.
  void _appendPage(TmdbPage<TmdbMovieDto> page) {
    final seen = {for (final movie in movies) movie.id};
    movies.addAll(page.results.where((movie) => seen.add(movie.id)));
    totalPages = min(page.totalPages, maxTmdbPage);
    nextPage = page.page + 1;
  }

  Future<void> _loadGenreNames() async {
    try {
      final genres = await tmdbApi.fetchGenres();
      genreNames = {for (final genre in genres) genre.id: genre.name};
      notifyIfAlive();
    } catch (_) {
      // 장르 이름은 부가 정보입니다. 다음 loadInitial에서 다시 시도합니다.
    }
  }
}
