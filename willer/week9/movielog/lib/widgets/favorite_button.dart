import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Consumer 사용 가능

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../view_models/favorite_detail_view_model.dart';

class FavoriteButton extends StatelessWidget { // 영화 상세 제목 오른쪽의 북마크 버튼
  const FavoriteButton({super.key});

  Future<void> _toggle(BuildContext context, FavoriteDetailViewModel vm) async {
    await vm.toggle();
    if (!context.mounted) return;
    final message = vm.errorMessage ?? (vm.isFavorite ? '즐겨찾기에 추가했습니다.' : '즐겨찾기에서 삭제했습니다.'); // 문구는 서버 결과를 따름
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar(); // 떠 있는 Snackbar를 먼저 치움. 연타해도 줄 서지 않음
    messenger.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FavoriteDetailViewModel>( // 북마크 영역만 다시 그림
      builder: (context, vm, _) {
        final busy = vm.isLoading || vm.isSaving;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container( // 테두리가 있는 네모 칸. 요청 중에는 아이콘 대신 인디케이터
              width: 62,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border.all(color: AppColors.violetLight, width: 1.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: busy
                  ? const Center(
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.violet),
                      ),
                    )
                  : !vm.hasLoadedStatus // 첫 여부 조회에 실패하면 같은 자리에 새로고침 버튼
                      ? IconButton(
                          tooltip: '여부 다시 확인',
                          color: AppColors.violet,
                          onPressed: vm.load,
                          icon: const Icon(Icons.refresh),
                        )
                      : IconButton(
                          color: AppColors.violet,
                          onPressed: () => _toggle(context, vm),
                          icon: Icon(vm.isFavorite ? Icons.bookmark : Icons.bookmark_border, size: 30), // 서버에서 확인한 값으로만 바뀜
                        ),
            ),
            const SizedBox(height: 6),
            Text(
              '즐겨찾기',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.violet, fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ],
        );
      },
    );
  }
}
