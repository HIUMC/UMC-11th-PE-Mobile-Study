import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:movielog/theme/app_colors.dart';
import 'package:movielog/theme/app_text_style.dart';
import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/widgets/app_bottom_nav_bar.dart';
import 'package:movielog/widgets/common_app_bar.dart';
import 'package:movielog/widgets/stat_item.dart';

class MyScreen extends StatelessWidget {
  const MyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final member = auth.member;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(title: '내 프로필'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            children: [
              Container(
                width: 120,
                height: 120,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                    width: 3,
                  ),
                ),
                child: const ClipOval(
                  child: Image(
                    image: AssetImage(
                      'assets/images/profile/profile_movielog.jpg',
                    ),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (member != null)
                Text(member.nickname, style: AppTextStyles.titleLarge)
              else if (auth.memberStatus == MemberLoadStatus.error)
                TextButton(
                  onPressed: auth.loadMember,
                  child: const Text('내 정보를 불러오지 못했습니다. 다시 시도'),
                )
              else
                const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 12),
              Text(
                '매주 주말엔 영화관으로 출근하는 프로 관람객. 좋은 영화를 보고 기록하는 것을 좋아합니다.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                ),
                child: const Text(
                  '프로필 수정',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 24),
              const Row(
                children: [
                  Expanded(
                    child: StatItem(label: '본 영화', value: '342'),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatItem(label: '평점', value: '4.2'),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatItem(label: '즐겨찾기', value: '58'),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('선호하는 장르', style: AppTextStyles.titleMedium),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _GenreChip(label: '드라마'),
                  _GenreChip(label: 'SF'),
                  _GenreChip(label: '애니메이션'),
                ],
              ),
              const SizedBox(height: 28),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('내가 등록한 평점', style: AppTextStyles.titleMedium),
                trailing: const Icon(Icons.chevron_right),
                enabled: member != null,
                onTap: () => context.push('/my/ratings'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('내 즐겨찾기', style: AppTextStyles.titleMedium),
                trailing: const Icon(Icons.chevron_right),
                // 내 정보로 현재 세션을 확인한 뒤에만 들어갈 수 있습니다.
                enabled: member != null,
                onTap: () => context.push('/my/favorites'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '로그아웃',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.error,
                  ),
                ),
                onTap: auth.logout,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(current: NavTab.my),
    );
  }
}

class _GenreChip extends StatelessWidget {
  const _GenreChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        label,
        style: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
