import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../core/network/api_error.dart';
import '../core/session/session_guard.dart';
import '../core/utils/map_bounded.dart';
import '../core/utils/safe_notify.dart';
import '../data/models/favorite_list_item.dart';
import '../data/services/favorite_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'auth_view_model.dart';
import 'load_phase.dart';

class FavoritesViewModel extends ChangeNotifier with SafeNotify { // 내 즐겨찾기 목록. 즐겨찾기 응답에 TMDB 영화 정보를 붙여 카드로 만듦
  FavoritesViewModel({
    required this.favoriteApi,
    required this.tmdbApi,
    required this.sessionGuard,
    required this.accountId,
    required this.auth,
    this.enrichmentConcurrency = 5,
  });

  final FavoriteApiService favoriteApi;
  final TmdbMovieService tmdbApi;
  final SessionGuard sessionGuard;
  final String accountId;
  final AuthViewModel auth;
  final int enrichmentConcurrency; // TMDB 동시 요청 최대 개수

  LoadPhase phase = LoadPhase.idle;
  List<FavoriteListItem> items = const [];
  String? errorMessage;
  int _refreshGeneration = 0; // refresh 번호표. 연달아 부르면 마지막 요청만 반영

  bool _stale(int sessionGeneration) => !sessionGuard.isCurrent(sessionGeneration, accountId) || isDisposed;

  Future<FavoriteListItem> _enrich(FavoriteListItem item) async { // 카드 하나의 영화 정보를 가져옴. 실패해도 예외 대신 실패 카드로 바꿈
    try {
      final movie = await tmdbApi.fetchMovieDetail(item.favorite.movieId);
      return FavoriteListItem(favorite: item.favorite, movie: movie);
    } catch (_) {
      return FavoriteListItem(favorite: item.favorite, errorMessage: '영화 정보를 불러오지 못했습니다.');
    }
  }

  Future<void> refresh() async { // 세션 확인 → 목록 조회 → 영화 정보 보충 → 상태 결정
    final sessionGeneration = sessionGuard.generation;
    if (_stale(sessionGeneration)) return;
    final refreshGeneration = ++_refreshGeneration;
    bool isLatest() => refreshGeneration == _refreshGeneration;
    phase = LoadPhase.loading;
    errorMessage = null;
    notifyIfAlive();
    try {
      final favorites = await favoriteApi.fetchMyFavorites();
      if (_stale(sessionGeneration) || !isLatest()) return;
      final enriched = await mapBounded( // 즐겨찾기가 많아도 한 번에 최대 5개만 요청
        favorites.map((favorite) => FavoriteListItem(favorite: favorite)),
        enrichmentConcurrency,
        _enrich,
      );
      if (_stale(sessionGeneration) || !isLatest()) return;
      items = enriched;
      phase = items.isEmpty ? LoadPhase.empty : LoadPhase.ready;
    } on DioException catch (error) {
      if (isSessionExpiredCode(apiErrorCode(error))) {
        if (!_stale(sessionGeneration)) await auth.expireSession(); // 현재 세션의 401만 로그아웃으로 이어짐
        return;
      }
      if (_stale(sessionGeneration) || !isLatest()) return;
      phase = LoadPhase.error;
      errorMessage = '즐겨찾기를 불러오지 못했습니다.';
    } catch (_) {
      if (_stale(sessionGeneration) || !isLatest()) return;
      phase = LoadPhase.error;
      errorMessage = '즐겨찾기를 불러오지 못했습니다.';
    } finally {
      if (!_stale(sessionGeneration) && isLatest()) notifyIfAlive();
    }
  }

  Future<void> retryMovie(int movieId) async { // 영화 정보를 못 가져온 카드 하나만 다시 조회. 다른 카드는 그대로 둠
    final sessionGeneration = sessionGuard.generation;
    final refreshGeneration = _refreshGeneration;
    final index = items.indexWhere((item) => item.favorite.movieId == movieId);
    if (_stale(sessionGeneration) || index == -1 || items[index].isRetrying) return;

    items = [...items]..[index] = FavoriteListItem(favorite: items[index].favorite, isRetrying: true); // 새 목록으로 바꿔야 화면이 바뀐 걸 앎
    notifyIfAlive();

    final updated = await _enrich(items[index]);
    if (_stale(sessionGeneration) || refreshGeneration != _refreshGeneration) return; // 그 사이 목록을 새로 불러왔으면 버림
    final current = items.indexWhere((item) => item.favorite.movieId == movieId);
    if (current == -1) return;
    items = [...items]..[current] = updated;
    notifyIfAlive();
  }
}
