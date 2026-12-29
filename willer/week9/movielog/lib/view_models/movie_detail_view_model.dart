import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'; // ChangeNotifier 사용 가능

import '../core/network/api_error.dart';
import '../data/models/movie_record_models.dart';
import '../data/models/rating_dto.dart';
import '../data/models/rating_request.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/movie_record_api_service.dart';
import '../data/services/rating_api_service.dart';
import 'auth_view_model.dart';
import 'signup_view_model.dart'; // SubmitStatus를 같이 씀

class MovieDetailViewModel extends ChangeNotifier { // 영화 상세의 영화 정보와 평점 등록 상태. 수정, 삭제는 마이페이지 몫
  MovieDetailViewModel(this._ratingService, this._movieRecordService, this._auth, this.movie);
  final RatingApiService _ratingService;
  final MovieRecordApiService _movieRecordService; // 평점과 즐겨찾기를 한 번에 저장
  final AuthViewModel _auth; // 등록 결과를 세션 목록에 넣고, 401이면 세션 정리를 요청
  final TmdbMovieDto movie;

  SubmitStatus submitStatus = SubmitStatus.idle;
  String? submitMessage; // 실패했을 때 서버 message
  String? submitCode; // 실패했을 때 서버 code. Dialog를 닫을지 열어둘지 화면이 정할 때 씀
  RatingDto? createdRating; // 등록 응답으로 받은 Rating 객체. 하단에 결과를 보여줌
  bool _disposed = false; // 화면을 나간 뒤 도착한 응답을 막음

  Future<void> saveRating({
    required int score,
    String? comment,
    required bool useMovieRecord, // 즐겨찾기하지 않은 영화면 movie-records, 이미 즐겨찾기한 영화면 평점 API
    required bool addToFavorites,
  }) async {
    if (submitStatus == SubmitStatus.submitting) return; // 연속 탭 방지
    final version = _auth.sessionVersion;

    submitStatus = SubmitStatus.submitting;
    submitMessage = null;
    submitCode = null;
    notifyListeners();

    try {
      final RatingDto rating;
      if (useMovieRecord) {
        final record = await _movieRecordService.create(
          CreateMovieRecordRequest(
            movieId: movie.id,
            score: score,
            comment: comment,
            addToFavorites: addToFavorites, // false면 응답의 favorite이 null
          ),
        );
        rating = record.rating;
      } else {
        rating = await _ratingService.createRating(
          CreateRatingRequest(
            movieId: movie.id, // TMDB 영화 id
            score: score,
            comment: comment,
          ),
        );
      }
      if (_disposed || version != _auth.sessionVersion) return; // 로그아웃 뒤 늦게 온 응답은 버림
      _auth.addSessionRating(rating);
      createdRating = rating;
      submitStatus = SubmitStatus.success;
    } on DioException catch (error) {
      if (_disposed || version != _auth.sessionVersion) return;
      submitStatus = SubmitStatus.error;
      submitCode = apiErrorCode(error);
      if (isSessionExpiredCode(submitCode)) { // 만료면 세션 정리. Router가 /login으로 보냄
        submitMessage = '로그인이 만료됐어요. 다시 로그인해 주세요.';
        await _auth.expireSession();
        return;
      }
      submitMessage = error.response == null
          ? '네트워크 연결을 확인해 주세요.' // 서버 응답 자체가 없으면 네트워크 실패
          : writeErrorMessage(error); // 400, 409 같은 실패는 서버 message를 그대로 씀
    } catch (_) {
      if (_disposed) return;
      submitStatus = SubmitStatus.error;
      submitMessage = '평점을 저장하지 못했습니다. 잠시 후 다시 시도해 주세요.';
    }
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
