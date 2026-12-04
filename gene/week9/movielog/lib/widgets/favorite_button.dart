import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:movielog/theme/app_colors.dart';
import 'package:movielog/view_models/favorite_detail_view_model.dart';

/// 영화 상세의 제목·정보 텍스트 오른쪽에 두는 북마크 버튼입니다.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key});

  /// 서버 요청 결과를 Snackbar로 안내합니다.
  Future<void> _toggle(BuildContext context, FavoriteDetailViewModel vm) async {
    final completed = await vm.toggle();
    if (!completed || !context.mounted) return;
    final message =
        vm.errorMessage ?? (vm.isFavorite ? '즐겨찾기에 추가했습니다.' : '즐겨찾기에서 삭제했습니다.');
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FavoriteDetailViewModel>();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 62,
          height: 64,
          child: vm.isLoading || vm.isSaving
              ? const Center(
                  child: SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  ),
                )
              : IconButton(
                  tooltip: vm.isFavorite ? '즐겨찾기 해제' : '즐겨찾기 추가',
                  color: AppColors.primary,
                  onPressed: vm.hasLoadedStatus
                      ? () => _toggle(context, vm)
                      : null,
                  icon: Icon(
                    vm.isFavorite ? Icons.bookmark : Icons.bookmark_border,
                  ),
                ),
        ),
        const Text(
          '즐겨찾기',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        // 첫 여부 조회에 실패했을 때만 새로고침 버튼을 보여 줍니다.
        if (!vm.hasLoadedStatus && !vm.isLoading && vm.errorMessage != null)
          SizedBox(
            width: 62,
            child: IconButton(
              tooltip: '여부 다시 확인',
              color: AppColors.primary,
              onPressed: vm.load,
              icon: const Icon(Icons.refresh),
            ),
          ),
      ],
    );
  }
}
