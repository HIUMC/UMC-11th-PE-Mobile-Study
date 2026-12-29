import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart'; // SvgPicture를 쓰려면 필요. Flutter 기본 기능으로느 SVG를 그릴 수 없어서 외부 패키지 사용

import 'theme/app_text_styles.dart';
import 'widgets/movielog_button.dart';

class StartScreen extends StatelessWidget { // 스플래시. 저장된 토큰을 확인하는 동안 보여주고, 확인 실패면 재시도 버튼
  const StartScreen({super.key, this.message, this.onRetry});

  final String? message; // 확인 실패 문구
  final VoidCallback? onRetry; // null이면 확인 중, 있으면 확인 실패 상태

  @override
  Widget build(BuildContext context) {
    return Scaffold( // 화면 한 장의 뼈대. appBar, body, floatingActionButton, bottomNavigationBar 같은 자리를 미리 잡아둔 틀
      body: SafeArea( // 지금은 body만 사용. 시작 화면은 상단바 없는 전체 화면이라서. SafeArea가 없으면 상태바와 겹쳐서 글자가 잘림.
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween, // 위쪽 소개 묶음과 아래쪽 로딩, 재시도 영역을 양 끝으로
            children: [
              Column(
                children: [
                  const SizedBox(height: 32),
                  const Text('FLUTTER 9주차', style: AppTextStyles.bodySmall),
                  const SizedBox(height: 64),
                  SvgPicture.asset(
                    'assets/logos/movielog_logo.svg', // 경로는 pubspec.yaml의 assets:에 등록한 폴더 안이어야 함.
                    width: 72,
                    height: 72,
                    semanticsLabel: 'MovieLog 로고', // 스크린 리더용 설명. 화면엔 안보임.
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    '영화의 순간을\n기록하세요',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '보고 싶은 영화부터 나만의 평점까지\n한곳에서 관리해요',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
              if (onRetry == null) // 시작하기 버튼 자리를 로딩, 재시도로 바꿈
                const CircularProgressIndicator()
              else
                Column(
                  children: [
                    Text(message ?? '로그인 상태를 확인하지 못했어요.', style: AppTextStyles.bodySmall),
                    const SizedBox(height: 12),
                    MovieLogButton(
                      label: '다시 시도',
                      width: double.infinity,
                      onPressed: onRetry,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
