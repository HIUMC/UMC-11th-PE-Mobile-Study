import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/data/services/movie_list_preference.dart';
import 'package:movielog/theme/app_colors.dart';
import 'package:movielog/view_models/load_phase.dart';
import 'package:movielog/view_models/movie_list_view_model.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';
import 'package:movielog/widgets/app_bottom_nav_bar.dart';
import 'package:movielog/widgets/movie_list/movie_grid.dart';
import 'package:movielog/widgets/movie_list/movie_list_empty.dart';
import 'package:movielog/widgets/movie_list/movie_list_error.dart';
import 'package:movielog/widgets/movie_list/movie_list_loading.dart';
import 'package:movielog/widgets/movie_page_footer.dart';

/// TMDB 영화 목록 화면.
///
/// 장르·정렬 선택은 [MovieListViewModel], page 조회는 [PagedMoviesViewModel]이 관리합니다.
class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key});

  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  /// 첫 진입·새로고침·재시도에서 1 page부터 다시 불러옵니다.
  Future<void> _reload() async {
    final filter = context.read<MovieListViewModel>();
    final paged = context.read<PagedMoviesViewModel>();
    // 장르 목록을 아직 받지 못했다면 저장된 장르를 복원한 뒤 조회합니다.
    if (filter.genres.isEmpty) await filter.load();
    await paged.loadInitial(genreId: filter.selectedGenreId);
  }

  /// 이전 장르의 응답이 아직 오지 않았어도 바꿀 수 있습니다.
  /// 늦게 도착한 응답은 PagedMoviesViewModel이 버립니다.
  void _selectGenre(int? genreId) {
    final filter = context.read<MovieListViewModel>();
    if (genreId == filter.selectedGenreId) return;
    filter.selectGenre(genreId);
    context.read<PagedMoviesViewModel>().loadInitial(genreId: genreId);
  }

  Widget _buildMovies(MovieListViewModel filter, PagedMoviesViewModel paged) {
    return switch (paged.phase) {
      LoadPhase.idle || LoadPhase.loading => const MovieListLoading(),
      LoadPhase.error => MovieListError(
        message: paged.errorMessage ?? '영화 목록을 불러오지 못했습니다.',
        onRetry: _reload,
      ),
      LoadPhase.empty => MovieListEmpty(
        // 장르 필터 때문에 비었다면 '전체 장르 보기'를 제공합니다.
        onShowAll: filter.isFiltered ? () => _selectGenre(null) : null,
      ),
      LoadPhase.ready => MovieGrid(
        movies: filter.sortOrder.apply([
          for (final dto in paged.movies) dto.toMovie(paged.genreNames),
        ]),
        footer: MoviePageFooter(vm: paged),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: const Text(
          '영화',
          style: TextStyle(
            fontFamily: 'Manrope',
            color: AppColors.primary,
            fontSize: 22,
            fontWeight: FontWeight.w500,
            height: 28 / 22,
          ),
        ),
        actions: [
          const _SortMenu(),
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.textSecondary),
            tooltip: '영화 검색',
            onPressed: () => context.push('/movies/search'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: _GenreChips(onSelected: _selectGenre),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _reload,
              child: Consumer2<MovieListViewModel, PagedMoviesViewModel>(
                builder: (context, filter, paged, child) =>
                    _buildMovies(filter, paged),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNavBar(current: NavTab.movies),
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu();

  @override
  Widget build(BuildContext context) {
    final sortOrder = context.select<MovieListViewModel, MovieSortOrder>(
      (vm) => vm.sortOrder,
    );
    return PopupMenuButton<MovieSortOrder>(
      tooltip: '정렬: ${sortOrder.label}',
      initialValue: sortOrder,
      onSelected: context.read<MovieListViewModel>().selectSortOrder,
      icon: const Icon(Icons.sort, color: AppColors.textSecondary),
      itemBuilder: (context) => [
        for (final order in MovieSortOrder.values)
          CheckedPopupMenuItem(
            value: order,
            checked: order == sortOrder,
            child: Text(order.label),
          ),
      ],
    );
  }
}

/// TMDB 장르 목록으로 만든 Chip. 맨 앞의 '전체'는 genreId가 null입니다.
class _GenreChips extends StatelessWidget {
  const _GenreChips({required this.onSelected});

  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MovieListViewModel>();
    final chips = <(int?, String)>[
      (null, MovieListPreference.allGenre),
      for (final genre in viewModel.genres) (genre.id, genre.name),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: chips.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (id, name) = chips[index];
          return Align(
            alignment: Alignment.topCenter,
            child: _GenreChip(
              label: name,
              isSelected: id == viewModel.selectedGenreId,
              onTap: () => onSelected(id),
            ),
          );
        },
      ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  const _GenreChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(onTap: onTap, child: _buildChip()),
    );
  }

  Widget _buildChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary : AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(9999),
        boxShadow: isSelected
            ? const [
                BoxShadow(
                  color: AppColors.shadowSubtle,
                  blurRadius: 1,
                  offset: Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Manrope',
          color: isSelected ? AppColors.white : AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w500,
          height: 16 / 12,
        ),
      ),
    );
  }
}
