import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:movielog/core/network/api_error.dart';
import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/core/utils/safe_notify.dart';
import 'package:movielog/data/services/favorite_api_service.dart';

/// 영화 상세 화면의 즐겨찾기 여부 조회와 등록·해제를 담당합니다.
class FavoriteDetailViewModel extends ChangeNotifier with SafeNotify {
  FavoriteDetailViewModel({
    required this.movieId,
    required this.favoriteApi,
    required this.sessionGuard,
    required this.accountId,
  });

  /// TMDB 영화 ID. 즐겨찾기 경로에는 favoriteId가 아니라 이 값을 씁니다.
  final int movieId;
  final FavoriteApiService favoriteApi;
  final SessionGuard sessionGuard;
  final String accountId;

  bool isFavorite = false; // 서버에서 확인한 값
  bool hasLoadedStatus = false;
  bool isLoading = false; // 첫 여부 조회 중
  bool isSaving = false; // 등록·해제 중
  String? errorMessage;

  ({int generation, bool ok}) _snapshot() {
    final generation = sessionGuard.generation;
    return (generation: generation, ok: _isCurrent(generation));
  }

  bool _isCurrent(int generation) =>
      !isDisposed && sessionGuard.isCurrent(generation, accountId);

  Future<void> load() async {
    if (isLoading || isSaving) return;
    final snap = _snapshot();
    if (!snap.ok) return;
    isLoading = true;
    errorMessage = null;
    notifyIfAlive();
    try {
      final result = await favoriteApi.checkFavorite(movieId: movieId);
      if (!_isCurrent(snap.generation)) return;
      isFavorite = result.isFavorite;
      hasLoadedStatus = true;
    } catch (_) {
      if (!_isCurrent(snap.generation)) return;
      errorMessage = '즐겨찾기 여부를 확인하지 못했습니다.';
    } finally {
      if (_isCurrent(snap.generation)) {
        isLoading = false;
        notifyIfAlive();
      }
    }
  }

  /// 서버 성공을 확인한 뒤에 북마크 상태를 바꿉니다. 요청 중에는 중복 탭을 막습니다.
  ///
  /// 요청을 보내지 않았거나 그 사이 세션이 바뀌었으면 false를 돌려줍니다.
  /// 이때는 화면에 결과를 안내하지 않습니다.
  Future<bool> toggle() async {
    if (isSaving || isLoading || !hasLoadedStatus) return false;
    final snap = _snapshot();
    if (!snap.ok) return false;
    final before = isFavorite;
    isSaving = true;
    errorMessage = null;
    notifyIfAlive();
    try {
      if (before) {
        await favoriteApi.deleteFavorite(movieId: movieId);
      } else {
        await favoriteApi.addFavorite(movieId: movieId);
      }
      if (!_isCurrent(snap.generation)) return false;
      isFavorite = !before;
    } catch (error) {
      if (!_isCurrent(snap.generation)) return false;
      final code = error is DioException ? apiErrorCode(error) : null;
      switch (code) {
        // 이미 등록(409)이거나 이미 해제(404)이면 다시 보내지 않고 서버의 여부로 맞춥니다.
        case 'FAVORITE409_1' || 'FAVORITE404_1':
          return await _syncWithServer(snap.generation);
        // 같은 404라도 회원이 없는 경우는 즐겨찾기 없음과 구분합니다.
        case 'MEMBER404_1':
          errorMessage = '회원 정보를 찾을 수 없습니다.';
        default:
          errorMessage = before ? '즐겨찾기 해제에 실패했습니다.' : '즐겨찾기 등록에 실패했습니다.';
      }
    } finally {
      if (_isCurrent(snap.generation)) {
        isSaving = false;
        notifyIfAlive();
      }
    }
    return true;
  }

  Future<bool> _syncWithServer(int generation) async {
    try {
      final synced = await favoriteApi.checkFavorite(movieId: movieId);
      if (!_isCurrent(generation)) return false;
      isFavorite = synced.isFavorite;
    } catch (_) {
      if (!_isCurrent(generation)) return false;
      errorMessage = '서버 상태를 다시 확인하지 못했습니다.';
    }
    return true;
  }
}
