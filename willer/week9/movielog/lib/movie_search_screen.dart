import 'dart:async'; // Timer 사용 가능

import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Consumer, context.read 사용 가능

import 'data/models/tmdb_movie_dto.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';
import 'view_models/load_phase.dart';
import 'view_models/paged_movies_view_model.dart';
import 'widgets/movie_page_footer.dart';
import 'widgets/movie_row_card.dart';
import 'widgets/movielog_button.dart';

class MovieSearchScreen extends StatefulWidget { // 영화 검색. 영화 목록과 다른 PagedMoviesViewModel 인스턴스를 씀
  const MovieSearchScreen({super.key, required this.onOpenMovie});

  final Future<void> Function(TmdbMovieDto movie) onOpenMovie;

  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  final _text = TextEditingController(); // 현재 입력값을 읽음
  Timer? _debounce; // 입력이 멈춘 뒤 한 번만 검색하려고 쓰는 타이머
  String? _inputError;

  void _submitSearch(String value) { // 제출하거나 입력이 500ms 멈췄을 때. 새 검색은 page 1부터
    _debounce?.cancel(); // 제출했으면 기다리던 자동 검색은 취소
    final query = value.trim();
    if (query.isEmpty) { // 빈 검색어는 서버에 보내지 않음
      setState(() => _inputError = '검색어를 입력해 주세요.');
      return;
    }
    if (_inputError != null) setState(() => _inputError = null);
    context.read<PagedMoviesViewModel>().loadInitial(query: query); // 이전 결과를 비우고 generation을 올려서 늦은 응답을 버림
  }

  void _onChanged(String value) { // 글자를 칠 때마다 이전 타이머를 취소하고 새로 시작
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return; // 화면이 사라졌으면 아무것도 안 함
      if (value.trim().isEmpty) return; // 지우는 중이면 요청 없이 안내도 띄우지 않음
      _submitSearch(value);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel(); // 대기 중인 타이머가 dispose 뒤에 실행되지 않게 함
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold( // root Navigator 위라 하단 탭 없음
      appBar: AppBar(
        title: const Text('영화 검색', style: AppTextStyles.appBarTitle),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _text,
              textInputAction: TextInputAction.search, // 키보드 제출 버튼을 검색으로 표시
              onSubmitted: _submitSearch,
              onChanged: _onChanged,
              decoration: InputDecoration(
                hintText: '영화 제목을 입력하세요',
                errorText: _inputError,
                suffixIcon: TextButton(
                  onPressed: () => _submitSearch(_text.text),
                  child: Text('검색', style: AppTextStyles.bodySmall.copyWith(color: AppColors.violet, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
          Expanded(
            child: Consumer<PagedMoviesViewModel>(
              builder: (context, vm, _) {
                return switch (vm.phase) {
                  LoadPhase.idle => const Center(child: Text('검색어를 입력해 주세요.', style: AppTextStyles.bodySmall)), // 처음 들어온 상태
                  LoadPhase.loading => const Center(child: CircularProgressIndicator()),
                  LoadPhase.empty => const Center(child: Text('검색 결과가 없습니다.', style: AppTextStyles.titleMedium)), // 결과 없음은 idle과 구분
                  LoadPhase.error => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(vm.errorMessage ?? '검색 결과를 불러오지 못했습니다.', style: AppTextStyles.titleMedium),
                          const SizedBox(height: 24),
                          MovieLogButton(label: '다시 시도', width: 200, onPressed: () => vm.loadInitial(query: vm.query)), // 같은 검색어로 첫 page부터
                        ],
                      ),
                    ),
                  LoadPhase.ready => ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: vm.movies.length + 1, // 마지막 칸은 footer
                      itemBuilder: (context, index) {
                        if (index == vm.movies.length) return MoviePageFooter(vm: vm, moreLabel: '검색 결과 더 보기');
                        final movie = vm.movies[index];
                        return MovieRowCard(movie: movie, onTap: () => widget.onOpenMovie(movie));
                      },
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
