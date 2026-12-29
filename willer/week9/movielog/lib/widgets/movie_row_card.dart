import 'package:flutter/material.dart';

import '../data/models/tmdb_movie_dto.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'tmdb_poster_image.dart';

class MovieRowCard extends StatelessWidget { // 포스터가 왼쪽에 있는 가로 카드. 내 즐겨찾기와 검색 결과가 같이 씀
  const MovieRowCard({
    super.key,
    required this.movie,
    this.label, // 제목, 연도 아래 보라색 한 줄. 없으면 안 그림
    this.onTap,
  });

  final TmdbMovieDto movie;
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date = movie.releaseDate;
    final year = date != null && date.length >= 4 ? date.substring(0, 4) : null; // 'yyyy-mm-dd'에서 연도만

    return MovieRowFrame(
      onTap: onTap,
      poster: TmdbPosterImage(posterPath: movie.posterPath, width: 78, height: 112),
      children: [
        Text(movie.title, style: AppTextStyles.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
        if (year != null) ...[
          const SizedBox(height: 8),
          Text(year, style: AppTextStyles.bodySmall),
        ],
        if (label != null) ...[
          const SizedBox(height: 8),
          Text(label!, style: AppTextStyles.bodySmall.copyWith(color: AppColors.violet, fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}

class MovieRowFrame extends StatelessWidget { // 가로 카드의 테두리와 배치만 담당. 영화 정보를 못 가져온 카드도 같은 틀을 씀
  const MovieRowFrame({
    super.key,
    required this.poster,
    required this.children,
    this.onTap,
  });

  final Widget poster;
  final List<Widget> children; // 포스터 오른쪽 글 묶음
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque, // 빈 공간까지 카드 전체가 탭을 받음
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.fieldBorder, width: 1.5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(borderRadius: BorderRadius.circular(8), child: poster),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
          ],
        ),
      ),
    );
  }
}
