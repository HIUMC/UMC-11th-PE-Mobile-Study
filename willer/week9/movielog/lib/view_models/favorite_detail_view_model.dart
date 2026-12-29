import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../core/network/api_error.dart';
import '../core/session/session_guard.dart';
import '../core/utils/safe_notify.dart';
import '../data/services/favorite_api_service.dart';
import 'auth_view_model.dart';

class FavoriteDetailViewModel extends ChangeNotifier with SafeNotify { // 영화 상세의 북마크 상태. 서버 값만 믿고 먼저 바꾸지 않음
  FavoriteDetailViewModel({
    required this.movieId,
    required this.favoriteApi,
    required this.sessionGuard,
    required this.accountId,
    required this.auth,
  });

  final int movieId; // TMDB 영화 id. 즐겨찾기 경로에는 favoriteId가 아니라 이 값을 씀
  final FavoriteApiService favoriteApi;
  final SessionGuard sessionGuard;
  final String accountId; // 이 ViewModel을 만든 계정의 email
  final AuthViewModel auth; // 만료 토큰이면 세션 정리를 요청

  bool isFavorite = false; // 서버에서 확인한 값
  bool hasLoadedStatus = false; // 첫 여부 조회가 성공했는지. 실패하면 북마크를 누를 수 없음
  bool isLoading = false; // 첫 여부 조회 중
  bool isSaving = false; // 등록, 해제 중
  String? errorMessage;

  ({int generation, bool ok}) _snapshot() { // 요청 시점의 세션 번호와, 지금 요청해도 되는지를 한 번에 돌려줌
    final generation = sessionGuard.generation;
    return (
      generation: generation,
      ok: sessionGuard.isCurrent(generation, accountId) && !isDisposed,
    );
  }

  bool _stale(int generation) => !sessionGuard.isCurrent(generation, accountId) || isDisposed; // 로그아웃, 계정 전환, 화면 이탈이면 true

  Future<bool> _handleExpired(DioException error, int generation) async { // 만료 토큰이면 현재 세션일 때만 한 번 정리
    if (!isSessionExpiredCode(apiErrorCode(error))) return false;
    if (!_stale(generation)) await auth.expireSession(); // 이전 계정의 늦은 401은 현재 계정을 로그아웃시키지 않음
    return true;
  }

  Future<void> load() async {
    if (isLoading || isSaving) return;
    final snap = _snapshot();
    if (!snap.ok) return;
    isLoading = true;
    errorMessage = null;
    notifyIfAlive();
    try {
      final result = await favoriteApi.checkFavorite(movieId: movieId);
      if (_stale(snap.generation)) return;
      isFavorite = result.isFavorite;
      hasLoadedStatus = true;
    } on DioException catch (error) {
      if (await _handleExpired(error, snap.generation)) return;
      if (_stale(snap.generation)) return;
      errorMessage = '즐겨찾기 여부를 확인하지 못했습니다.';
    } catch (_) {
      if (_stale(snap.generation)) return;
      errorMessage = '즐겨찾기 여부를 확인하지 못했습니다.';
    } finally {
      if (!_stale(snap.generation)) {
        isLoading = false;
        notifyIfAlive();
      }
    }
  }

  Future<void> toggle() async { // 서버 성공을 확인한 뒤에 북마크를 바꿈. 요청 중에는 중복 탭을 막음
    if (isSaving || isLoading || !hasLoadedStatus) return;
    final snap = _snapshot();
    if (!snap.ok) return;
    final before = isFavorite;
    isSaving = true;
    errorMessage = null;
    notifyIfAlive();
    try {
      if (before) {
        await favoriteApi.deleteFavorite(movieId: movieId);
      } else {
        await favoriteApi.addFavorite(movieId: movieId); // timeout이어도 자동으로 다시 보내지 않음
      }
      if (_stale(snap.generation)) return;
      isFavorite = !before;
    } on DioException catch (error) {
      if (await _handleExpired(error, snap.generation)) return;
      if (_stale(snap.generation)) return;
      final code = apiErrorCode(error);
      if (code == 'FAVORITE409_1' || code == 'FAVORITE404_1') { // 이미 등록, 이미 해제면 다시 POST하지 않고 서버의 현재 여부로 맞춤
        try {
          final synced = await favoriteApi.checkFavorite(movieId: movieId);
          if (_stale(snap.generation)) return;
          isFavorite = synced.isFavorite;
        } catch (_) {
          if (_stale(snap.generation)) return;
          isFavorite = before;
          errorMessage = '서버 상태를 다시 확인하지 못했습니다.';
        }
      } else {
        isFavorite = before; // 실패하면 이전 아이콘 유지
        errorMessage = before ? '즐겨찾기 해제에 실패했습니다.' : '즐겨찾기 등록에 실패했습니다.';
      }
    } catch (_) {
      if (_stale(snap.generation)) return;
      isFavorite = before;
      errorMessage = before ? '즐겨찾기 해제에 실패했습니다.' : '즐겨찾기 등록에 실패했습니다.';
    } finally {
      if (!_stale(snap.generation)) {
        isSaving = false;
        notifyIfAlive();
      }
    }
  }
}
