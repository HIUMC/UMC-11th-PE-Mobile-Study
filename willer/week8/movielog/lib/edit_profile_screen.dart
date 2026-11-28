import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart'; // GoRouter.of 사용 가능
import 'package:provider/provider.dart'; // context.read, context.select, Consumer 사용 가능

import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';
import 'view_models/auth_view_model.dart';
import 'view_models/edit_profile_view_model.dart';
import 'widgets/movielog_button.dart';

class EditProfileScreen extends StatefulWidget { // 닉네임만 수정. 이메일은 읽기 전용
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final member = context.read<AuthViewModel>().member;
    _controller = TextEditingController(text: member?.nickname ?? ''); // 현재 닉네임으로 채워서 시작
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _hasChanges(String? currentNickname) => _controller.text.trim() != (currentNickname ?? ''); // 저장 안 한 변경이 있는지

  Future<void> _submit() async {
    final viewModel = context.read<EditProfileViewModel>();
    final messenger = ScaffoldMessenger.of(context); // await 뒤에 context를 쓰지 않게 미리 꺼냄
    final router = GoRouter.of(context);

    final success = await viewModel.save(_controller.text);
    if (!mounted) return;

    if (success) {
      messenger.showSnackBar(const SnackBar(content: Text('프로필을 수정했어요.')));
      router.pop(); // 마이페이지는 이미 새 닉네임을 보여주고 있음
    } else if (viewModel.message != null) { // 입력칸과 무관한 실패만 Snackbar. 길이, 중복은 입력칸 아래
      messenger.showSnackBar(SnackBar(content: Text(viewModel.message!)));
    }
  }

  Future<void> _confirmLeave() async { // 변경 내용이 있을 때 뒤로가기 확인
    final router = GoRouter.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => const _DiscardChangesDialog(),
    );
    if (leave == true && mounted) router.pop(); // 나가기면 마이페이지로, 계속 수정이면 그대로
  }

  @override
  Widget build(BuildContext context) {
    final email = context.select<AuthViewModel, String?>((auth) => auth.member?.email);
    final currentNickname = context.select<AuthViewModel, String?>((auth) => auth.member?.nickname);

    return Consumer<EditProfileViewModel>(
      builder: (context, viewModel, child) {
        final saving = viewModel.status == EditProfileStatus.saving;
        return PopScope(
          canPop: !saving && !_hasChanges(currentNickname), // 저장 중이거나 변경이 있으면 바로 닫히지 않음
          onPopInvokedWithResult: (didPop, result) {
            if (didPop || saving) return; // 이미 닫혔거나 저장 중이면 아무것도 안 함
            _confirmLeave();
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('프로필 수정', style: AppTextStyles.appBarTitle),
              centerTitle: true,
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    const Text('이메일 (변경할 수 없습니다)', style: AppTextStyles.label),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: email,
                      enabled: false, // 읽기 전용
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: AppColors.fieldFill, // 수정할 수 없는 칸이라 회색 배경
                      ),
                    ),
                    const SizedBox(height: 32),
                    const Text('닉네임', style: AppTextStyles.label),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _controller,
                      enabled: !saving,
                      maxLength: 12, // 아래에 4 / 12처럼 글자 수가 표시됨
                      onChanged: (_) => setState(() {}), // 변경 여부에 따라 뒤로가기 동작이 바뀌게 다시 그림
                      decoration: InputDecoration(errorText: viewModel.nicknameError), // 길이, 중복 오류
                    ),
                    const Spacer(), // 저장 버튼을 아래로 밈
                    MovieLogButton(
                      label: '저장',
                      width: double.infinity,
                      isLoading: saving, // 저장 중이면 회색 버튼과 인디케이터
                      onPressed: saving ? null : _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DiscardChangesDialog extends StatelessWidget { // 변경 내용을 버릴지 묻는 Dialog. true면 나가기
  const _DiscardChangesDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min, // 내용물 크기만큼만 차지
          children: [
            const Text('변경 내용을 버릴까요?', style: AppTextStyles.titleMedium),
            const SizedBox(height: 12),
            const Text('저장하지 않은 내용은 사라집니다.', style: AppTextStyles.bodySmall),
            const SizedBox(height: 40),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44, // 옆의 나가기 버튼과 높이를 맞춤
                    child: TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.violetSoft,
                        foregroundColor: AppColors.violet,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('계속 수정'),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: MovieLogButton(
                    label: '나가기',
                    width: double.infinity,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
