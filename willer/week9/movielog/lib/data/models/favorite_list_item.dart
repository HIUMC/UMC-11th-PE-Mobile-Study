import 'favorite_response_dto.dart';
import 'tmdb_movie_dto.dart';

class FavoriteListItem { // 내 즐겨찾기 카드 하나. 자체 API의 즐겨찾기와 TMDB 영화 정보를 movieId로 합친 것
  const FavoriteListItem({
    required this.favorite,
    this.movie,
    this.errorMessage,
    this.isRetrying = false,
  });

  final FavoriteResponseDto favorite;
  final TmdbMovieDto? movie; // TMDB 조회에 실패하면 null. 이 카드만 placeholder로 보여줌
  final String? errorMessage;
  final bool isRetrying; // 이 카드만 다시 조회하는 중

  bool get hasMovie => movie != null;
}
