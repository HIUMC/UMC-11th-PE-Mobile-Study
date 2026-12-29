import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../core/network/api_error.dart';
import '../data/models/rating_with_movie.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/rating_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'auth_view_model.dart';

enum MyRatingsLoadStatus { idle, loading, success, empty } // 서버 목록 GET이 없어서 조회 실패 상태가 없음

class MyRatingsViewModel extends ChangeNotifier { // 이번 로그인에서 등록한 평점 목록. 서버 목록 GET 대신 AuthViewModel의 세션 목록을 씀
  MyRatingsViewModel(this._service, this._movieService, this._auth);
  final RatingApiService _service;
  final TmdbMovieService _movieService;
  final AuthViewModel _auth;
  final Map<int, TmdbMovieDto?> _movieCache = {}; // 같은 movieId는 TMDB에 한 번만 물어봄. 없는 영화는 null로 기억
  int _requestVersion = 0; // 요청 번호표. 다르면 이전 요청의 응답이라 버림
  bool _disposed = false; // 화면을 나간 뒤 도착한 응답을 막음

  List<RatingWithMovie> ratings = const [];
  MyRatingsLoadStatus status = MyRatingsLoadStatus.idle;
  String? message; // 일부 영화 정보를 못 가져왔다는 안내

  bool isEditing = false; // 다중 선택 모드
  final Set<int> selectedRatingIds = {}; // 선택한 ratingId. Set이라 같은 id가 두 번 들어가지 않음
  bool isDeletingSelected = false; // 다중 삭제 중이면 오버레이를 띄우고 이탈을 막음

  Future<void> load() async { // 세션 평점의 movieId로 TMDB 제목, 포스터를 붙임
    if (_disposed) return; // 쓰기 응답을 기다리는 사이 화면을 나갔으면 그리지 않음
    final version = ++_requestVersion;
    status = MyRatingsLoadStatus.loading;
    message = null;
    notifyListeners();

    final entries = <RatingWithMovie>[];
    var missingMovies = 0;
    for (final rating in List.of(_auth.sessionRatings)) { // 기다리는 사이 원본이 바뀌어도 되게 복사본을 돎
      if (_disposed || version != _requestVersion) return;
      if (!_movieCache.containsKey(rating.movieId)) {
        try {
          _movieCache[rating.movieId] = await _movieService.findMovieById(rating.movieId);
        } on DioException {
          // 일시적인 네트워크 실패는 캐시하지 않음. 다음 로딩에서 다시 시도
        }
      }
      final movie = _movieCache[rating.movieId];
      if (movie == null) missingMovies++;
      entries.add(RatingWithMovie(rating: rating, movie: movie)); // 영화 정보가 없어도 평점은 남김
    }
    if (_disposed || version != _requestVersion) return;
    ratings = entries;
    status = entries.isEmpty ? MyRatingsLoadStatus.empty : MyRatingsLoadStatus.success;
    if (missingMovies > 0) {
      message = '일부 영화 정보를 가져오지 못해 제목, 포스터를 대신 표시합니다.';
    }
    notifyListeners();
  }

  Future<void> _handleWriteError(DioException error, int ratingId) async { // code로 다음 행동만 정함. 문구는 서버 message
    final code = apiErrorCode(error);
    if (isSessionExpiredCode(code)) {
      await _auth.expireSession(); // signedOut이 되면 Router가 /login으로 보냄
      return;
    }
    if (code == 'RATING403_1' || code == 'RATING404_1') { // 내 평점이 아니거나 이미 없는 평점이라 목록에서 뺌
      _auth.removeSessionRating(ratingId);
      await load();
    }
  }

  Future<void> updateRating({
    required int ratingId,
    required int score,
    String? comment,
  }) async {
    final version = _auth.sessionVersion;
    try {
      final updated = await _service.updateRating(
        ratingId: ratingId,
        score: score,
        comment: comment, // Dialog가 기존 코멘트로 채워서 넘기므로 지우지 않는 한 유지됨
      );
      if (_disposed || version != _auth.sessionVersion) return; // 로그아웃 뒤 늦게 온 응답은 버림
      _auth.replaceSessionRating(updated); // 수정 응답의 Rating 객체로 교체
    } on DioException catch (error) {
      if (!_disposed && version == _auth.sessionVersion) await _handleWriteError(error, ratingId);
      rethrow; // 쓰기 실패일 때만 Dialog가 실패로 처리
    }
    await load();
  }

  Future<void> deleteRating(int ratingId) async {
    final version = _auth.sessionVersion;
    try {
      await _service.deleteRating(ratingId);
      if (_disposed || version != _auth.sessionVersion) return;
      _auth.removeSessionRating(ratingId);
    } on DioException catch (error) {
      if (!_disposed && version == _auth.sessionVersion) await _handleWriteError(error, ratingId);
      rethrow;
    }
    await load(); // 마지막 항목을 지웠으면 여기서 Empty가 됨
  }

  void startEditing() {
    isEditing = true;
    notifyListeners();
  }

  void cancelEditing() { // 선택을 모두 풀고 기본 목록으로
    isEditing = false;
    selectedRatingIds.clear();
    notifyListeners();
  }

  void toggleSelection(int ratingId) {
    if (!selectedRatingIds.remove(ratingId)) selectedRatingIds.add(ratingId); // 이미 있으면 빼고 없으면 넣음
    notifyListeners();
  }

  Future<int> deleteSelectedRatings() async { // 실패한 개수를 돌려줌
    if (isDeletingSelected || selectedRatingIds.isEmpty) return 0;
    final version = _auth.sessionVersion;
    isDeletingSelected = true;
    notifyListeners();
    var failed = 0;
    try {
      for (final ratingId in selectedRatingIds.toList()) { // 원본 Set을 돌면서 지우면 에러라 복사본을 돎
        try {
          await _service.deleteRating(ratingId);
          if (version != _auth.sessionVersion) return failed; // 도중에 로그아웃되면 멈춤
          _auth.removeSessionRating(ratingId);
          selectedRatingIds.remove(ratingId); // 성공한 것만 선택에서 뺌
        } on DioException catch (error) {
          if (isSessionExpiredCode(apiErrorCode(error))) { // 만료면 나머지는 보내지 않고 세션 정리
            await _auth.expireSession();
            return failed;
          }
          failed++; // 실패한 항목은 선택 상태로 남김
        }
      }
      if (_disposed) return failed;
      if (failed == 0) isEditing = false; // 전부 지웠으면 기본 목록으로
      await load();
    } finally {
      isDeletingSelected = false; // 예상하지 못한 오류에도 오버레이를 내림
      if (!_disposed) notifyListeners();
    }
    return failed;
  }

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }
}
