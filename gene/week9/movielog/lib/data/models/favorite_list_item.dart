import 'package:movielog/data/models/favorite_response_dto.dart';
import 'package:movielog/data/tmdb/tmdb_dto.dart';

/// MovieLog 즐겨찾기 하나와 같은 movieId의 TMDB 영화 정보를 묶은 카드 데이터입니다.
class FavoriteListItem {
  const FavoriteListItem({
    required this.favorite,
    this.movie,
    this.errorMessage,
  });

  final FavoriteResponseDto favorite;
  final TmdbMovieDto? movie; // TMDB 조회에 실패하면 null입니다.
  final String? errorMessage;

  bool get hasMovie => movie != null;
}
