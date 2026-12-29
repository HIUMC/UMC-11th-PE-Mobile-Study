import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../core/utils/safe_notify.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/models/tmdb_movie_page.dart';
import '../data/services/tmdb_movie_service.dart';
import 'load_phase.dart';

class PagedMoviesViewModel extends ChangeNotifier with SafeNotify { // TMDB 목록을 한 page씩 불러옴. 영화 목록과 검색이 인스턴스를 따로 만들어 씀
  PagedMoviesViewModel({required this.tmdbApi});

  final TmdbMovieService tmdbApi;

  static const maxTmdbPage = 500; // TMDB는 page 500까지만 조회 가능

  LoadPhase phase = LoadPhase.idle;
  final List<TmdbMovieDto> movies = []; // 지금 보여주는 영화
  int nextPage = 1; // 다음에 요청할 page. 실패하면 그대로 둬서 같은 page를 다시 요청
  int totalPages = 1; // 서버 total_pages와 500 중 작은 값
  bool isLoadingMore = false; // 다음 page 요청 중. 기존 목록은 지우지 않음
  bool get hasMore => nextPage <= totalPages;
  String? errorMessage; // 첫 조회 실패 문구
  String? loadMoreError; // 다음 page 실패 문구. 목록 아래에만 보여줌
  int _requestGeneration = 0; // 조건이 바뀔 때마다 올라감. 다르면 이전 조건의 늦은 응답이라 버림
  ({int? genreId, String query}) _condition = (genreId: null, query: ''); // 지금 장르와 검색어

  String get query => _condition.query;
  int? get genreId => _condition.genreId;

  Future<void> loadInitial({int? genreId, String query = ''}) async { // 조건이 바뀌거나 다시 시도할 때. 목록과 page를 비우고 첫 page부터
    if (isDisposed) return;
    _condition = (genreId: genreId, query: query.trim());
    final generation = ++_requestGeneration;
    phase = LoadPhase.loading;
    errorMessage = null;
    loadMoreError = null;
    isLoadingMore = false; // 이전 조건의 하단 로딩, 오류가 남지 않게 같이 초기화
    movies.clear();
    nextPage = 1;
    totalPages = 1;
    notifyIfAlive();
    try {
      final page = await _fetchPage(1, _condition);
      if (generation != _requestGeneration || isDisposed) return;
      _applyFirstPage(page);
    } catch (_) {
      if (generation != _requestGeneration || isDisposed) return;
      phase = LoadPhase.error;
      errorMessage = _condition.query.isEmpty ? '영화 목록을 불러오지 못했습니다.' : '검색 결과를 불러오지 못했습니다.';
    } finally {
      if (generation == _requestGeneration && !isDisposed) notifyIfAlive();
    }
  }

  Future<void> loadNextPage() async { // 더 보기. 실패해도 nextPage를 올리지 않음
    if (isDisposed || isLoadingMore || !hasMore || phase != LoadPhase.ready) return;
    final generation = _requestGeneration;
    final pageToLoad = nextPage;
    isLoadingMore = true;
    loadMoreError = null;
    notifyIfAlive();
    try {
      final page = await _fetchPage(pageToLoad, _condition);
      if (generation != _requestGeneration || isDisposed) return;
      _appendPage(page);
    } catch (_) {
      if (generation != _requestGeneration || isDisposed) return;
      loadMoreError = _condition.query.isEmpty ? '추가 영화 조회에 실패했습니다.' : '추가 검색 결과 조회에 실패했습니다.';
    } finally {
      if (generation == _requestGeneration && !isDisposed) {
        isLoadingMore = false;
        notifyIfAlive();
      }
    }
  }

  Future<TmdbMoviePageDto> _fetchPage(int page, ({int? genreId, String query}) condition) async {
    final result = condition.query.isNotEmpty
        ? await tmdbApi.searchMovies(page: page, query: condition.query)
        : await tmdbApi.discoverMovies(page: page, genreId: condition.genreId);
    if (result.page != page || result.totalPages < 0) { // 요청한 page와 다른 응답이면 실패로 처리
      throw const FormatException('TMDB page metadata is inconsistent.');
    }
    return result;
  }

  void _applyFirstPage(TmdbMoviePageDto page) {
    movies
      ..clear()
      ..addAll(_dedupe(page.results));
    totalPages = page.totalPages > maxTmdbPage ? maxTmdbPage : page.totalPages;
    nextPage = page.page + 1;
    phase = movies.isEmpty ? LoadPhase.empty : LoadPhase.ready;
  }

  void _appendPage(TmdbMoviePageDto page) {
    movies.addAll(_dedupe(page.results)); // 이미 있는 영화는 빼고 뒤에 붙임
    totalPages = page.totalPages > maxTmdbPage ? maxTmdbPage : page.totalPages;
    nextPage = page.page + 1; // 성공했을 때만 다음 page로
  }

  List<TmdbMovieDto> _dedupe(List<TmdbMovieDto> incoming) { // page가 바뀌어도 같은 영화가 다시 올 수 있어서 movieId로 거름
    final seen = movies.map((movie) => movie.id).toSet();
    return incoming.where((movie) => seen.add(movie.id)).toList(growable: false); // add가 false면 이미 있던 id
  }
}
