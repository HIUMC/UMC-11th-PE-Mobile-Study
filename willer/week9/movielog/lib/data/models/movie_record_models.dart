import 'favorite_response_dto.dart';
import 'rating_dto.dart';

class CreateMovieRecordRequest { // 평점과 즐겨찾기를 한 번에 저장하는 요청 body
  const CreateMovieRecordRequest({
    required this.movieId,
    required this.score,
    this.comment,
    required this.addToFavorites,
  });

  final int movieId;
  final int score; // 1~5 정수
  final String? comment;
  final bool addToFavorites; // 필수. false면 평점만 저장

  Map<String, dynamic> toJson() => {
        'movieId': movieId,
        'score': score,
        if (comment != null && comment!.trim().isNotEmpty) 'comment': comment!.trim(), // 비어 있으면 키를 넣지 않음
        'addToFavorites': addToFavorites,
      };
}

class MovieRecordResult { // 저장된 평점과 즐겨찾기. addToFavorites가 false면 favorite이 null인 게 정상
  const MovieRecordResult({required this.rating, this.favorite});

  factory MovieRecordResult.fromJson(Map<String, dynamic> json) {
    final favorite = json['favorite'];
    return MovieRecordResult(
      rating: RatingDto.fromJson(json['rating'] as Map<String, dynamic>),
      favorite: favorite == null ? null : FavoriteResponseDto.fromJson(favorite),
    );
  }

  final RatingDto rating;
  final FavoriteResponseDto? favorite;
}
