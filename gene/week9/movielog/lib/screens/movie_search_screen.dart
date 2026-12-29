import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/data/movies.dart';
import 'package:movielog/theme/app_colors.dart';
import 'package:movielog/theme/app_text_style.dart';
import 'package:movielog/view_models/load_phase.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';
import 'package:movielog/widgets/common_app_bar.dart';
import 'package:movielog/widgets/movie_list/movie_grid.dart';
import 'package:movielog/widgets/movie_list/movie_list_error.dart';
import 'package:movielog/widgets/movie_list/scrollable_fill.dart';
import 'package:movielog/widgets/movie_page_footer.dart';

/// 영화 검색 화면입니다. (경로: /movies/search)
/// 검색어를 제출할 때만 요청하고, 빈 검색어는 서버에 보내지 않습니다.
class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key, required this.onOpenMovie});

  final ValueChanged<Movie> onOpenMovie;

  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final _controller = TextEditingController();

  /// 마지막으로 제출한 검색어. 입력칸을 고쳐도 재시도는 이 값으로 합니다.
  String _submittedQuery = '';
  String? _inputError;

  void _submitSearch(String value) {
    final query = value.trim();
    if (query.isEmpty) {
      setState(() => _inputError = '검색어를 입력해 주세요.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _inputError = null;
      _submittedQuery = query;
    });
    context.read<PagedMoviesViewModel>().loadInitial(query: query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CommonAppBar(
        title: '영화 검색',
        centerTitle: true,
        onBack: () => context.pop(),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onSubmitted: _submitSearch,
                      decoration: InputDecoration(
                        labelText: '검색어',
                        errorText: _inputError,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: '검색',
                    onPressed: () => _submitSearch(_controller.text),
                    icon: const Icon(Icons.search, color: AppColors.primary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Consumer<PagedMoviesViewModel>(
                builder: (context, vm, _) => _buildResult(vm),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(PagedMoviesViewModel vm) {
    return switch (vm.phase) {
      LoadPhase.idle => const ScrollableFill(
        child: Text('보고 싶은 영화를 검색해 보세요.', style: AppTextStyles.bodyMedium),
      ),
      LoadPhase.loading => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      LoadPhase.error => MovieListError(
        message: vm.errorMessage ?? '검색 결과를 불러오지 못했습니다.',
        onRetry: () => vm.loadInitial(query: _submittedQuery),
      ),
      LoadPhase.empty => ScrollableFill(
        child: Text(
          "'$_submittedQuery' 검색 결과가 없습니다.",
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium,
        ),
      ),
      LoadPhase.ready => MovieGrid(
        movies: [for (final dto in vm.movies) dto.toMovie(vm.genreNames)],
        onOpenMovie: widget.onOpenMovie,
        footer: MoviePageFooter(vm: vm),
      ),
    };
  }
}
