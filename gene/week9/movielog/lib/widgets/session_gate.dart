import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:movielog/core/session/session_guard.dart';
import 'package:movielog/theme/app_colors.dart';
import 'package:movielog/view_models/auth_view_model.dart';
import 'package:movielog/widgets/common_app_bar.dart';
import 'package:movielog/widgets/movie_list/movie_list_error.dart';

/// 내 정보가 현재 세션과 일치할 때만 [builder]를 보여줍니다.
///
/// [builder]가 받는 key는 계정이나 세션이 바뀔 때만 달라집니다.
/// ChangeNotifierProvider에 지정하면 이전 사용자의 ViewModel을 버리고 새로 만듭니다.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key, required this.title, required this.builder});

  final String title;
  final Widget Function(
    BuildContext context,
    Key sessionKey,
    String accountId,
    SessionGuard guard,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final guard = context.read<SessionGuard>();
    final member = auth.member;

    if (member != null && guard.accountId == member.email) {
      return builder(
        context,
        ValueKey('${member.email}:${guard.generation}'),
        member.email,
        guard,
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CommonAppBar(
        title: title,
        centerTitle: true,
        onBack: () => Navigator.maybePop(context),
      ),
      body: auth.memberStatus == MemberLoadStatus.error
          ? MovieListError(
              message: '내 정보를 불러오지 못했습니다.',
              onRetry: auth.loadMember,
            )
          : const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
    );
  }
}
