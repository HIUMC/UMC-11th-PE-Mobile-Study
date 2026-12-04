import 'package:flutter/material.dart';

import 'package:movielog/data/movies.dart';
import 'package:movielog/widgets/movie_list/movie_card.dart';

const movieGridPadding = EdgeInsets.fromLTRB(16, 0, 16, 16);

/// 영화 카드와 Skeleton 카드가 같은 배치를 쓰도록 공유합니다.
const movieGridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,
  crossAxisSpacing: 16,
  mainAxisSpacing: 24,
  mainAxisExtent: 316.5,
);

class MovieGrid extends StatelessWidget {
  const MovieGrid({
    super.key,
    required this.movies,
    this.onOpenMovie,
    this.footer,
  });

  final List<Movie> movies;

  /// null이면 [MovieCard]의 기본 동작(영화 상세로 이동)을 씁니다.
  final ValueChanged<Movie>? onOpenMovie;

  /// 카드 아래에 이어서 스크롤되는 위젯 (더 보기 버튼 등)
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final onOpenMovie = this.onOpenMovie;
    return CustomScrollView(
      // 항목이 적어도 당겨서 새로고침이 동작하도록 항상 스크롤 가능하게 둡니다.
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: movieGridPadding,
          sliver: SliverGrid.builder(
            gridDelegate: movieGridDelegate,
            itemCount: movies.length,
            itemBuilder: (context, index) {
              final movie = movies[index];
              return MovieCard(
                movie: movie,
                onTap: onOpenMovie == null ? null : () => onOpenMovie(movie),
              );
            },
          ),
        ),
        if (footer != null) SliverToBoxAdapter(child: footer),
      ],
    );
  }
}
