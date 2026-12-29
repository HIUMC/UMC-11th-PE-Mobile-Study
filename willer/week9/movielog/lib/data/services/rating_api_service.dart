import 'package:dio/dio.dart';

import '../../core/network/api_error.dart';
import '../models/common_response.dart';
import '../models/rating_dto.dart';
import '../models/rating_request.dart';

RatingDto parseRatingResult(Object? data) { // 등록, 수정 응답의 result를 Rating 객체로 바꿈
  if (data is! Map<String, dynamic>) throw StateError('평점 응답 형식이 올바르지 않습니다.');
  final common = CommonResponse<RatingDto>.fromJson(
    data,
    (value) => RatingDto.fromJson(value as Map<String, dynamic>),
  );
  final rating = common.result;
  if (rating == null) throw StateError('평점 result가 없습니다.');
  return rating;
}

List<RatingDto> parseRatingList(Object? data) { // 유저별 조회는 공통 Wrapper 없이 배열이 바로 옴
  if (data is! List) throw StateError('평점 목록 응답은 배열이어야 합니다.');
  return data.map((value) => RatingDto.fromJson(value as Map<String, dynamic>)).toList();
}

class RatingApiService { // 워크북 서버의 평점 조회, 등록, 수정, 삭제를 담당. 화면 상태는 없음
  RatingApiService(this._publicDio, this._authDio);
  final Dio _publicDio; // 공개 조회용. 토큰이 붙지 않음
  final Dio _authDio; // 등록, 수정, 삭제용. Interceptor가 토큰을 붙임

  Future<List<RatingDto>> fetchMyRatings(int memberId) async { // 공개 API라 memberId path를 그대로 씀
    final response = await _publicDio.get('/v8/members/$memberId/ratings');
    return parseRatingList(response.data);
  }

  Future<RatingDto> createRating(CreateRatingRequest request) async { // body에도 path에도 memberId가 없음
    final response = await _authDio.post('/v8/ratings', data: request.toJson());
    return parseRatingResult(response.data); // 저장된 Rating 객체 전체가 옴
  }

  Future<RatingDto> updateRating({
    required int ratingId,
    required int score,
    String? comment,
  }) async {
    final response = await _authDio.patch(
      '/v8/ratings/$ratingId',
      data: {'score': score, 'comment': comment}, // 전체 교체라 comment를 빼면 기존 후기가 null로 덮여서 항상 같이 보냄
    );
    return parseRatingResult(response.data);
  }

  Future<void> deleteRating(int ratingId) async {
    final response = await _authDio.delete('/v8/ratings/$ratingId');
    if (response.statusCode != 200) { // 204가 아니라 200과 result null로 옴
      throw StateError('예상하지 못한 삭제 응답: ${response.statusCode}');
    }
  }
}

String writeErrorMessage(DioException error) { // 쓰기 실패 응답의 서버 message를 그대로 꺼냄
  return apiErrorMessage(error) ?? '요청에 실패했습니다. 잠시 후 다시 시도해 주세요.';
}
