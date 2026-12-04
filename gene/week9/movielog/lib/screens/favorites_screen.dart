import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/data/models/favorite_list_item.dart';
import 'package:movielog/data/movies.dart';
import 'package:movielog/theme/app_colors.dart';
import 'package:movielog/theme/app_text_style.dart';
import 'package:movielog/view_models/favorites_view_model.dart';
import 'package:movielog/view_models/load_phase.dart';
import 'package:movielog/widgets/common_app_bar.dart';
import 'package:movielog/widgets/movie_list/movie_card.dart';
import 'package:movielog/widgets/movie_list/movie_grid.dart';
import 'package:movielog/widgets/movie_list/movie_list_error.dart';
import 'package:movielog/widgets/movie_list/scrollable_fill.dart';
import 'package:movielog/widgets/movielog_button.dart';

/// 내 즐겨찾기 화면입니다. (경로: /my/favorites)
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, required this.onOpenMovie});

  /// 상세 화면을 열고, 사용자가 돌아오면 완료됩니다.
  final Future<void> Function(Movie movie) onOpenMovie;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<FavoritesViewModel>().refresh();
    });
  }

  /// 상세에서 즐겨찾기를 해제했을 수 있으므로 돌아오면 목록을 다시 조회합니다.
  Future<void> _openMovie(Movie movie) async {
    await widget.onOpenMovie(movie);
    if (!mounted) return;
    await context.read<FavoritesViewModel>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FavoritesViewModel>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CommonAppBar(
        title: '내 즐겨찾기',
        centerTitle: true,
        onBack: () => context.pop(),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: vm.refresh,
          child: switch (vm.phase) {
            LoadPhase.idle || LoadPhase.loading => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            LoadPhase.empty => const ScrollableFill(
              child: Text(
                '아직 즐겨찾기한 영화가 없습니다.',
                style: AppTextStyles.bodyMedium,
              ),
            ),
            LoadPhase.error => MovieListError(
              message: vm.errorMessage ?? '내 즐겨찾기 목록을 불러오지 못했습니다.',
              onRetry: vm.refresh,
            ),
            LoadPhase.ready => GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: movieGridPadding.copyWith(top: 16),
              gridDelegate: movieGridDelegate,
              itemCount: vm.items.length,
              itemBuilder: (context, index) => _buildCard(vm, vm.items[index]),
            ),
          },
        ),
      ),
    );
  }

  Widget _buildCard(FavoritesViewModel vm, FavoriteListItem item) {
    final movie = item.movie?.toMovie();
    if (movie != null) {
      return MovieCard(movie: movie, onTap: () => _openMovie(movie));
    }
    return _MissingMovieCard(
      item: item,
      isRetrying: vm.isRetrying(item.favorite.movieId),
      onRetry: () => vm.retryMovie(item.favorite),
    );
  }
}

/// TMDB 영화 정보를 가져오지 못한 카드. 이 카드만 다시 조회할 수 있습니다.
class _MissingMovieCard extends StatelessWidget {
  const _MissingMovieCard({
    required this.item,
    required this.isRetrying,
    required this.onRetry,
  });

  final FavoriteListItem item;
  final bool isRetrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            size: 40,
            color: AppColors.textTertiary,
          ),
          const SizedBox(height: 12),
          Text(
            '영화 #${item.favorite.movieId}',
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            item.errorMessage ?? '영화 정보가 없습니다.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
          const SizedBox(height: 12),
          MovieLogButton(
            width: 130,
            label: '정보 재조회',
            isLoading: isRetrying,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
