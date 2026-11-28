import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Consumer, context.read 사용 가능

import 'data/models/favorite_list_item.dart';
import 'data/models/tmdb_movie_dto.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';
import 'view_models/favorites_view_model.dart';
import 'view_models/load_phase.dart';
import 'widgets/movie_row_card.dart';
import 'widgets/movielog_button.dart';

class FavoritesScreen extends StatefulWidget { // 내 즐겨찾기. 상세에서 돌아오면 목록을 다시 조회
  const FavoritesScreen({super.key, required this.onOpenMovie});

  final Future<void> Function(TmdbMovieDto movie) onOpenMovie; // 상세로 이동하고 돌아올 때까지 기다림. 이동 방법은 Route가 정함

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { // build에서 조회하지 않고 처음 그린 뒤 한 번만
      if (mounted) context.read<FavoritesViewModel>().refresh();
    });
  }

  Future<void> _open(FavoritesViewModel vm, TmdbMovieDto movie) async {
    await widget.onOpenMovie(movie); // 상세에서 해제하고 뒤로가기할 때까지 기다림
    if (!mounted) return;
    await vm.refresh(); // 해제한 영화가 사라지게 다시 조회. ViewModel이 같은 세션인지 다시 확인
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold( // push로 열려서 왼쪽 뒤로가기 버튼이 자동으로 생김. root Navigator 위라 하단 탭 없음
      appBar: AppBar(
        title: const Text('내 즐겨찾기', style: AppTextStyles.appBarTitle),
        centerTitle: true,
      ),
      body: Consumer<FavoritesViewModel>(
        builder: (context, vm, _) {
          return switch (vm.phase) {
            LoadPhase.idle || LoadPhase.loading => const Center(child: CircularProgressIndicator()),
            LoadPhase.empty => const _FavoritesEmpty(),
            LoadPhase.error => Center( // 목록 조회 전체가 실패한 경우
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(vm.errorMessage ?? '즐겨찾기를 불러오지 못했습니다.', style: AppTextStyles.titleMedium),
                    const SizedBox(height: 24),
                    MovieLogButton(label: '다시 시도', width: 200, onPressed: vm.refresh),
                  ],
                ),
              ),
            LoadPhase.ready => RefreshIndicator( // 아래로 당겨서 새로고침
                onRefresh: vm.refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(), // 목록이 짧아도 당길 수 있게 함
                  padding: const EdgeInsets.all(16),
                  itemCount: vm.items.length,
                  itemBuilder: (context, index) {
                    final item = vm.items[index];
                    final movie = item.movie;
                    if (movie == null) return _FailedFavoriteCard(item: item, onRetry: () => vm.retryMovie(item.favorite.movieId)); // 영화 한 건만 실패한 경우
                    return MovieRowCard(
                      movie: movie,
                      label: '즐겨찾기한 영화',
                      onTap: () => _open(vm, movie),
                    );
                  },
                ),
              ),
          };
        },
      ),
    );
  }
}

class _FavoritesEmpty extends StatelessWidget { // 요청은 성공했지만 즐겨찾기가 0개
  const _FavoritesEmpty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bookmark_border, size: 32, color: AppColors.violet),
          SizedBox(height: 16),
          Text('아직 즐겨찾기한 영화가 없습니다.', style: AppTextStyles.titleMedium),
          SizedBox(height: 8),
          Text('영화 상세에서 북마크를 눌러보세요.', style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

class _FailedFavoriteCard extends StatelessWidget { // TMDB 정보를 못 가져온 카드. placeholder와 이 카드만 다시 조회하는 버튼
  const _FailedFavoriteCard({required this.item, required this.onRetry});

  final FavoriteListItem item;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return MovieRowFrame(
      poster: Container(width: 78, height: 112, color: AppColors.violetSoft), // 포스터 자리 placeholder
      children: [
        Text('영화 #${item.favorite.movieId}', style: AppTextStyles.titleMedium), // 제목을 모르니 movieId로 대신함
        const SizedBox(height: 8),
        Text(item.errorMessage ?? '영화 정보를 불러오지 못했습니다.', style: AppTextStyles.bodySmall),
        const SizedBox(height: 4),
        item.isRetrying
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: Text('정보 다시 불러오기', style: AppTextStyles.bodySmall.copyWith(color: AppColors.violet, fontWeight: FontWeight.w700)),
              ),
      ],
    );
  }
}
