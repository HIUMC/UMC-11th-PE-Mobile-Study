import 'package:dio/dio.dart';

import '../models/common_response.dart';
import '../models/favorite_check_dto.dart';
import '../models/favorite_response_dto.dart';

class FavoriteApiService { // 즐겨찾기 API 담당. 보호 Client라 토큰이 자동으로 붙음
  FavoriteApiService(this._dio);
  final Dio _dio;

  Future<FavoriteResponseDto> addFavorite({required int movieId}) async { // 201, result에 즐겨찾기 하나
    final response = await _dio.post('/v8/favorites', data: {'movieId': movieId});
    final body = CommonResponse<FavoriteResponseDto>.fromJson(
      response.data as Map<String, dynamic>,
      FavoriteResponseDto.fromJson,
    );
    return body.result!;
  }

  Future<List<FavoriteResponseDto>> fetchMyFavorites() async { // 200, result가 배열. 없으면 빈 배열. page 파라미터 없음
    final response = await _dio.get('/v8/favorites');
    final body = CommonResponse<List<FavoriteResponseDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (value) => (value as List<dynamic>).map(FavoriteResponseDto.fromJson).toList(),
    );
    return body.result ?? const [];
  }

  Future<FavoriteCheckDto> checkFavorite({required int movieId}) async { // 경로에는 favoriteId가 아니라 movieId
    final response = await _dio.get('/v8/favorites/$movieId');
    final body = CommonResponse<FavoriteCheckDto>.fromJson(
      response.data as Map<String, dynamic>,
      (value) => FavoriteCheckDto.fromJson(value, movieId: movieId),
    );
    return body.result!;
  }

  Future<void> deleteFavorite({required int movieId}) async { // 200, result null. body를 파싱하지 않고 예외가 없으면 성공
    await _dio.delete('/v8/favorites/$movieId');
  }
}
