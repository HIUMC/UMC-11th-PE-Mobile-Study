import 'package:flutter/foundation.dart';

import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/core/utils/map_bounded.dart';
import 'package:movielog/core/utils/safe_notify.dart';
import 'package:movielog/data/models/favorite_list_item.dart';
import 'package:movielog/data/models/favorite_response_dto.dart';
import 'package:movielog/data/services/favorite_api_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/data/tmdb/tmdb_dto.dart';
import 'package:movielog/view_models/load_phase.dart';

/// 내 즐겨찾기 목록(MovieLog)에 영화 정보(TMDB)를 movieId로 합칩니다.
class FavoritesViewModel extends ChangeNotifier with SafeNotify {
  FavoritesViewModel({
    required this.favoriteApi,
    required this.tmdbApi,
    required this.sessionGuard,
    required this.accountId,
    this.enrichmentConcurrency = 5,
  });

  final FavoriteApiService favoriteApi;
  final TmdbMovieService tmdbApi;
  final SessionGuard sessionGuard;
  final String accountId;
  final int enrichmentConcurrency;

  LoadPhase phase = LoadPhase.idle;
  List<FavoriteListItem> items = const [];
  String? errorMessage;
  int _refreshGeneration = 0;

  /// movieId → TMDB 공개 영화 정보. 사용자별 즐겨찾기 상태는 넣지 않습니다.
  /// 조회에 성공한 영화만 담아, 다시 불러올 때 같은 요청을 반복하지 않습니다.
  final Map<int, TmdbMovieDto> _movieById = {};
  final Set<int> _retryingMovieIds = {};

  bool isRetrying(int movieId) => _retryingMovieIds.contains(movieId);

  /// 즐겨찾기 목록을 다시 조회하고 TMDB 영화 정보를 최대 5개씩 보충합니다.
  Future<void> refresh() async {
    final sessionGeneration = sessionGuard.generation;
    if (isDisposed || !sessionGuard.isCurrent(sessionGeneration, accountId)) {
      return;
    }
    final refreshGeneration = ++_refreshGeneration;
    bool isStale() => _isStale(sessionGeneration, refreshGeneration);

    phase = LoadPhase.loading;
    errorMessage = null;
    _retryingMovieIds.clear();
    notifyIfAlive();
    try {
      final favorites = await favoriteApi.fetchMyFavorites();
      if (isStale()) return;
      final enriched = await mapBounded(
        favorites,
        enrichmentConcurrency,
        _attachMovie,
      );
      if (isStale()) return;
      items = enriched;
      phase = items.isEmpty ? LoadPhase.empty : LoadPhase.ready;
    } catch (_) {
      if (isStale()) return;
      phase = LoadPhase.error;
      errorMessage = '내 즐겨찾기 목록을 불러오지 못했습니다.';
    } finally {
      if (!isStale()) notifyIfAlive();
    }
  }

  /// 영화 정보를 가져오지 못한 카드 하나만 다시 조회합니다.
  Future<void> retryMovie(FavoriteResponseDto favorite) async {
    final movieId = favorite.movieId;
    final sessionGeneration = sessionGuard.generation;
    final refreshGeneration = _refreshGeneration;
    if (phase != LoadPhase.ready ||
        _isStale(sessionGeneration, refreshGeneration) ||
        !_retryingMovieIds.add(movieId)) {
      return;
    }
    notifyIfAlive();

    final retried = await _attachMovie(favorite);
    // 기다리는 동안 목록을 새로 불러왔다면 그 결과를 덮어쓰지 않습니다.
    if (_isStale(sessionGeneration, refreshGeneration)) return;
    _retryingMovieIds.remove(movieId);
    items = [
      for (final item in items)
        item.favorite.movieId == movieId ? retried : item,
    ];
    notifyIfAlive();
  }

  /// 한 건의 실패가 목록 전체의 실패가 되지 않도록 결과값으로 바꿉니다.
  Future<FavoriteListItem> _attachMovie(FavoriteResponseDto favorite) async {
    try {
      final movie = _movieById[favorite.movieId] ??= await tmdbApi
          .fetchMovieDetail(favorite.movieId);
      return FavoriteListItem(favorite: favorite, movie: movie);
    } catch (_) {
      return FavoriteListItem(
        favorite: favorite,
        errorMessage: '영화 정보를 불러오지 못했습니다.',
      );
    }
  }

  bool _isStale(int sessionGeneration, int refreshGeneration) =>
      isDisposed ||
      refreshGeneration != _refreshGeneration ||
      !sessionGuard.isCurrent(sessionGeneration, accountId);
}
