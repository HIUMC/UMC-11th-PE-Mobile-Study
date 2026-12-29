import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart'; // context.push 사용 가능
import 'package:provider/provider.dart'; // Consumer, context.watch, context.read 사용 가능

import 'data/models/tmdb_genre_dto.dart';
import 'data/models/tmdb_movie_dto.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';
import 'view_models/load_phase.dart';
import 'view_models/movie_list_view_model.dart';
import 'view_models/paged_movies_view_model.dart';
import 'widgets/movie_card.dart';
import 'widgets/movie_list_states.dart'; // Loading, Empty, Error 화면
import 'widgets/movie_page_footer.dart';

class MovieListScreen extends StatelessWidget { // 상태는 ViewModel이 들고 있어서 화면은 StatelessWidget
  const MovieListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('영화', style: AppTextStyles.appBarTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.violet),
            onPressed: () => context.push('/movies/search'), // push라서 뒤로가면 영화 목록으로 돌아옴
          ),
        ],
      ),
      body: Column(
        children: [
          const GenreChipBar(),
          Expanded( // Chip 줄을 뺀 나머지 공간을 목록이 차지
            child: Consumer<PagedMoviesViewModel>( // 목록 영역만 구독. 알림이 오면 builder만 다시 그림
              builder: (context, viewModel, child) {
                return switch (viewModel.phase) { // 상태 이름표를 보고 보여줄 위젯을 고름
                  LoadPhase.idle || LoadPhase.loading => const MovieListLoading(), // 첫 page만 화면 전체 로딩
                  LoadPhase.error => MovieListError(
                      message: viewModel.errorMessage,
                      onRetry: () => viewModel.loadInitial(genreId: viewModel.genreId), // 같은 장르로 첫 page부터 다시
                    ),
                  LoadPhase.empty => const MovieListEmpty(),
                  LoadPhase.ready => MovieGrid(
                      movieList: viewModel.movies,
                      genres: context.watch<MovieListViewModel>().genres,
                      footer: MoviePageFooter(vm: viewModel), // 다음 page는 기존 카드 아래에 이어 붙임
                    ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}

class GenreChipBar extends StatelessWidget { // 상단 장르 Chip 한 줄. 전체 + Genre API가 준 장르들
  const GenreChipBar({super.key});

  void _select(BuildContext context, int? genreId) { // Chip 표시를 바꾸고 새 조건의 첫 page를 요청
    context.read<MovieListViewModel>().selectGenre(genreId);
    context.read<PagedMoviesViewModel>().loadInitial(genreId: genreId); // generation이 올라가서 이전 장르의 늦은 응답은 버려짐
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MovieListViewModel>(); // Chip 줄 전체가 구독. 선택 장르가 바뀌면 다시 그림

    return SingleChildScrollView( // Chip이 화면 폭을 넘어서 가로로 스크롤
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        spacing: 8, // Chip 사이 간격
        children: [
          GenreChip(
            label: '전체',
            selected: viewModel.selectedGenreId == null, // 고른 장르가 없으면 전체가 선택된 상태
            onSelected: () => _select(context, null), // 전체는 null로 요청해서 with_genres를 안 보냄
          ),
          for (final genre in viewModel.genres) // Genre API가 준 장르마다 Chip 하나
            GenreChip(
              label: genre.name, // Chip에는 이름
              selected: viewModel.selectedGenreId == genre.id,
              onSelected: () => _select(context, genre.id), // 요청에는 id. 로딩 중에 바꿔도 이전 응답이 섞이지 않음
            ),
        ],
      ),
    );
  }
}

class GenreChip extends StatelessWidget { // Figma 모양의 장르 Chip 하나
  const GenreChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected, // null이면 비활성화
  });

  final String label;
  final bool selected;
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip( // 여러 개 중 하나만 고르는 Chip
      label: Text(label),
      selected: selected,
      onSelected: onSelected == null ? null : (_) => onSelected!(), // 눌렸는지 여부(bool)는 안 쓰고 할 일만 실행. null이면 Chip이 눌리지 않음
      showCheckmark: false, // Figma에 체크 표시 없음
      selectedColor: AppColors.violet, // 선택된 Chip 배경
      backgroundColor: AppColors.fieldFill, // 선택 안 된 Chip 배경
      side: BorderSide.none, // 테두리 없음
      shape: const StadiumBorder(), // 양 끝이 둥근 알약 모양
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.black, // 선택되면 흰 글자
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class MovieGrid extends StatelessWidget { // 영화 포스터 격자 목록과 맨 아래 footer
  const MovieGrid({
    super.key,
    required this.movieList,
    required this.genres,
    required this.footer,
    this.controller,
  });

  final List<TmdbMovieDto> movieList; // 지금까지 불러온 page의 영화 전부
  final List<TmdbGenreDto> genres; // 카드에 장르 이름을 붙일 때 씀
  final Widget footer; // 더 보기, 재시도, 끝 상태
  final ScrollController? controller; // 스크롤 위치를 볼 때만 넘김

  @override
  Widget build(BuildContext context) {
    final genreNames = {for (final genre in genres) genre.id: genre.name}; // 장르 id로 이름을 바로 찾게 Map으로 바꿈

    return CustomScrollView( // 격자와 가로로 꽉 찬 footer를 한 스크롤에 넣으려고 Sliver로 나눔
      controller: controller,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), // 격자 바깥 여백
          sliver: SliverGrid.builder(
            itemCount: movieList.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount( // 한 줄에 몇 개를 놓을지 직접 정하는 배치 규칙
              crossAxisCount: 2, // 한 줄에 2개
              crossAxisSpacing: 12, // 좌우 카드 사이 간격
              mainAxisSpacing: 16, // 위아래 카드 사이 간격
              childAspectRatio: 0.52, // 카드 가로 ÷ 세로. 포스터(2:3) 아래 제목과 연도 줄까지 들어가도록 세로를 넉넉하게
            ),
            itemBuilder: (context, index) {
              final movie = movieList[index];
              return MovieCard(
                movie: movie,
                genreName: genreNames[movie.genreIds.firstOrNull], // 첫 번째 장르 이름. 장르가 없거나 못 찾으면 null
              );
            },
          ),
        ),
        SliverToBoxAdapter(child: footer), // 일반 위젯을 Sliver 자리에 넣음
      ],
    );
  }
}
