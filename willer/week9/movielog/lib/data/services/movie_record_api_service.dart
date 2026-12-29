import 'package:dio/dio.dart';

import '../models/common_response.dart';
import '../models/movie_record_models.dart';

class MovieRecordApiService { // 평점과 즐겨찾기를 한 트랜잭션으로 저장하는 API. 보호 Client를 씀
  MovieRecordApiService(this._dio);
  final Dio _dio;

  Future<MovieRecordResult> create(CreateMovieRecordRequest request) async {
    final response = await _dio.post('/v8/movie-records', data: request.toJson());
    final body = CommonResponse<MovieRecordResult>.fromJson(
      response.data as Map<String, dynamic>,
      (value) => MovieRecordResult.fromJson(value as Map<String, dynamic>),
    );
    return body.result!;
  }
}
