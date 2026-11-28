import 'package:flutter/material.dart';

import '../theme/app_text_styles.dart';
import '../view_models/load_phase.dart';
import '../view_models/paged_movies_view_model.dart';
import 'movielog_button.dart';

class MoviePageFooter extends StatelessWidget { // 목록 맨 아래. 더 보기, 추가 로딩, 같은 page 재시도, 끝 상태
  const MoviePageFooter({
    super.key,
    required this.vm,
    this.moreLabel = '더 보기',
  });

  final PagedMoviesViewModel vm;
  final String moreLabel; // 검색 화면은 '검색 결과 더 보기'

  @override
  Widget build(BuildContext context) {
    if (!vm.hasMore && !vm.isLoadingMore && vm.loadMoreError == null) { // 마지막 page면 버튼을 숨기고 끝 상태만
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('모든 영화를 확인했습니다.', textAlign: TextAlign.center, style: AppTextStyles.bodySmall),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (vm.loadMoreError != null) ...[ // 기존 목록은 그대로 두고 아래에만 오류
            Text(vm.loadMoreError!, textAlign: TextAlign.center, style: AppTextStyles.bodySmall),
            const SizedBox(height: 12),
          ],
          MovieLogButton(
            width: double.infinity,
            label: vm.loadMoreError == null ? moreLabel : '다음 페이지 다시 시도', // 실패하면 같은 page를 다시 요청
            isLoading: vm.isLoadingMore, // 요청 중에는 버튼이 비활성되고 인디케이터
            onPressed: vm.phase == LoadPhase.ready ? vm.loadNextPage : null,
          ),
        ],
      ),
    );
  }
}
