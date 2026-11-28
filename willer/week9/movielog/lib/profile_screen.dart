import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart'; // context.push 사용 가능
import 'package:provider/provider.dart'; // context.watch 사용 가능

import 'data/models/member_info.dart';
import 'theme/app_colors.dart';
import 'theme/app_text_styles.dart';
import 'view_models/auth_view_model.dart';
import 'widgets/movielog_button.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>(); // 내 정보가 바뀌면 다시 그림. read면 닉네임 수정이 반영되지 않음
    final member = auth.member;

    if (member == null) { // MainScreen이 시작한 내 정보 로딩을 구독해서 화면 전체를 로딩이나 재시도로
      return Scaffold(
        appBar: const CommonAppBar(title: '내 프로필', centerTitle: true),
        body: Center(
          child: auth.memberStatus == MemberLoadStatus.error
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('내 정보를 불러오지 못했어요.', style: AppTextStyles.bodySmall),
                    const SizedBox(height: 16),
                    MovieLogButton(
                      label: '다시 시도',
                      width: 200,
                      onPressed: () => auth.loadMember(force: true),
                    ),
                  ],
                )
              : const CircularProgressIndicator(), // idle도 곧 로딩이 시작돼서 같이 처리
        ),
      );
    }

    return Scaffold(
      appBar: CommonAppBar(
        title: '내 프로필',
        actions: [
          TextButton(
            onPressed: auth.logout, // 토큰과 내 정보를 지우면 Router가 /login으로 보냄
            child: Text('로그아웃', style: AppTextStyles.bodySmall.copyWith(color: AppColors.violet)),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView( // 자식이 화면보다 길어지면 스크롤할 수 있게 해줌
          child: Padding( // 자식 주위에 여백을 만드는 역할
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(                      // Column의 교차축은 가로. 기본값이 center인데 그대로 두면 "선호하는 장르"
              crossAxisAlignment: CrossAxisAlignment.start, // 제목과 Chip들이 가운데로 몰림.
              children: [
                const SizedBox(height: 16), // 간격은 8배수
                ProfileHeader(member: member),
                const SizedBox(height: 24),
                const ProfileStats(),
                const SizedBox(height: 24),
                const MyRatingsEntry(), // 내가 등록한 평점 화면으로 들어가는 행
                const SizedBox(height: 12),
                const FavoritesEntry(), // 내 즐겨찾기 화면으로 들어가는 행. 평점 행 아래
                const SizedBox(height: 32),
                const FavoriteGenres(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
// Scaffold의 appBar 자리에 아무 위젯 못 받고, 높이를 미리 알려줄 수 있는 위젯만 받음. 그래서 PreferredSizeWidget이 필요!
// Dart는 클래스 하나만 상속할 수 있어서 StatelessWidget을 extends로 상속받고 PreferredSizeWidget은 구현만 하면 되서 implements로 받음
class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CommonAppBar({ // 생성자
    super.key,
    required this.title, // 필수. 이거 없이 CommonAppBar() 쓰면 에러남
    this.onBack, //선택. 안넘기면 null로 들어감
    this.actions, // 선택
    this.centerTitle = false, //
    this.titleStyle, // 선택
  });

  final String title; // 필드 선언. final이라 한 번 정해지면 안바뀜. StatelessWidget은 상태가 없어야해서 필드도 불변이어야 함.
  final VoidCallback? onBack; // void Function()의 별칭. 버튼 콜백에 딱 맞음
  final List<Widget>? actions; // 위젯 여러개를 받는 리스트. null일 수도 있음. AppBar 오른쪽에 버튼을 여러 개놓을 수 있어서 리스트.
  final bool centerTitle;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    return AppBar( // 위젯이 반환하는 건 결국 Flutter 기본 AppBar. CommonAppBar는 그걸 감싸서 기본값을 미리 채워둔 껍데기
      title: Text(
        title,
        style: titleStyle ?? // ??는 null 병합 연산자. 왼쪽이 null이면 오른쪽을 쓴다는 뜻
            AppTextStyles.titleLarge.copyWith(color: AppColors.violet), // 기존 스타일에서 약간 수정. AppBar 제목은 보라색
      ),
      centerTitle: centerTitle, // 받은 값을 그대로 넘김. 왼쪽은 AppBar 속성, 오른쪽은 CommonAppBar 필드
      leading: onBack == null // 삼항 연산자. onBack이 null이면 leading도 null로 넘기고, 아니면 뒤로가기 버튼을 만든다는 뜻
          ? null
          : IconButton(  // 지금은 onBack을 안넘겨서 버튼이 안그려짐.
              icon: const Icon(Icons.arrow_back),
              onPressed: onBack,
            ),
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight); //PreferredSizeWidget이 요구하는 유일한 멤버. 이걸 구현해야
                // Scaffold의 appBar 자리에 들어갈 수 있음. 
}

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.member});

  final MemberInfo member; // GET me로 받은 이메일, 닉네임, 가입일

  String get _joinedText { // 2026.10.10 가입 형식
    final date = member.createdAt;
    final month = date.month.toString().padLeft(2, '0'); // 한 자리 월은 앞에 0을 붙임
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}.$month.$day 가입';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity, // 바깥 Column이 start라서 가로를 꽉 채워야 가운데 정렬이 됨
      child: Column(
        children: [
          ClipOval( // 자식을 타원형으로 잘라내는 위젯
            child: Image.asset( // 화면에 직접 그리기
              'assets/images/profile/profile_movielog.jpg',
              width: 112,
              height: 112,
              fit: BoxFit.cover, // 빈공간이 생기면 어색해서 cover
            ),
          ),
          const SizedBox(height: 16), // 사진과 닉네임 사이 간격
          Text(member.nickname, style: AppTextStyles.titleLarge),
          const SizedBox(height: 8),
          Text(_joinedText, style: AppTextStyles.bodySmall),
          const SizedBox(height: 4),
          Text(member.email, style: AppTextStyles.bodySmall),
          const SizedBox(height: 16),
          const EditProfileButton(), // 수정 버튼을 별도의 위젯으로 뺌. 뺀 이유는 ProfileHeader가 너무 길어져서 헤더 코드 안에 섞이면 구조가 잘 보이지 않음.
        ],
      ),
    );
  }
}

class EditProfileButton extends StatelessWidget {
  const EditProfileButton({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () => context.push('/my/profile/edit'), // push라서 뒤로가면 마이페이지로 돌아옴
      style: TextButton.styleFrom(
        foregroundColor: AppColors.violet, // 글자색
        backgroundColor: AppColors.white, // 배경색
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), // 버튼 내부 여백
        side: const BorderSide(color: AppColors.violet), // 버튼 테두리
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8), // 모서리 반지름 8. 폭을 지정하지 않아서 버튼이 내용물 크기만큼 차지
        ),
      ),
      child: const Text('프로필 수정'),
    );
  }
}

class ProfileStats extends StatelessWidget {
  const ProfileStats({super.key});

  @override
  Widget build(BuildContext context) {
    return Row( // 통계 카드 가로로 배치
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: const [
        Expanded(child: StatItem(label: '본 영화', value: '342')), // Expanded는 자식이 Row나 Column에서 남은 공간을 다 차지하게 해줌. 자식이 3개라서 1/3씩 나눠가짐.
        Expanded(child: StatItem(label: '평점', value: '4.2')),
        Expanded(child: StatItem(label: '즐겨찾기', value: '58')),
      ],
    );
  }
}

class StatItem extends StatelessWidget { // 재사용 위젯. 달라지는 값만 파라미터로 받고 나머지 구조는 안에서 고정
  const StatItem({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container( // 배경색, 테두리, 둥근 모서리 필요해서 Container로 감쌈. 여백만 필요하다면 Padding으로 감싸도됨.
      margin: const EdgeInsets.symmetric(horizontal: 4), // 카드 사이 간격
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16), // 카드 내부 여백
      decoration: BoxDecoration( // Container.color가 아니라 decoration 안에 color를 넣음. 둘을 같이 쓰면 에러
        color: AppColors.white,
        border: Border.all(color: AppColors.gray.withValues(alpha: 0.3)), //Border.all(..)은 네 방향 전부 같은 테두리
        borderRadius: BorderRadius.circular(8), // 네 모서리 반지름 8
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min, // 이게 없으면 카드가 세로로 길어짐. min을 주면 내용물(라벨 + 간격 + 숫자) 크기만큼만 차지. 작은박스 안에 Column을 넣을때 필요
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4), // 라벨과 숫자 사이 간격
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(color: AppColors.violet), // 숫자 색만 보라로 바꿈
          ),
        ],
      ),
    );
  }
}

class MyRatingsEntry extends StatelessWidget { // 마이페이지에서 내가 등록한 평점 화면으로 들어가는 행
  const MyRatingsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text('내가 등록한 평점', style: AppTextStyles.titleMedium),
      trailing: const Icon(Icons.chevron_right, color: AppColors.violet),
      tileColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      shape: RoundedRectangleBorder( // 테두리와 둥근 모서리
        side: const BorderSide(color: AppColors.violetLight, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      onTap: () => context.push('/my/ratings'), // push라서 뒤로가면 마이페이지로 돌아옴
    );
  }
}

class FavoritesEntry extends StatelessWidget { // 마이페이지에서 내 즐겨찾기 화면으로 들어가는 행. 내 정보가 준비된 뒤에만 보임
  const FavoritesEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: const Text('내 즐겨찾기', style: AppTextStyles.titleMedium),
      trailing: const Icon(Icons.chevron_right, color: AppColors.violet),
      tileColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      shape: RoundedRectangleBorder( // 테두리와 둥근 모서리
        side: const BorderSide(color: AppColors.violetLight, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      onTap: () => context.push('/my/favorites'), // push라서 뒤로가면 마이페이지로 돌아옴
    );
  }
}

class FavoriteGenres extends StatelessWidget {
  const FavoriteGenres({super.key});

  static const genres = <String>['드라마', 'SF', '애니메이션'];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start, // 교차축(가로)을 왼쪽 정렬로
      children: [
        const Text('선호하는 장르', style: AppTextStyles.titleMedium), // 섹션 제목
        const SizedBox(height: 12), // 제목과 Chip 사이 간격
        Row(
          children: genres
              .map( // genres.map((genre) => 위젯)은 "문자열 3개짜리 리스트를 위젯 3개로 바꿔라"는 뜻. Chip을 세 번 복사 안해도됨
                (genre) => Container(
                  margin: const EdgeInsets.only(right: 8), //Chip 사이 간격
                  child: Chip(
                    label: Text(genre), // Chip안에 표시할 위젯. 
                    labelStyle: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.violet,
                    ),
                    backgroundColor: AppColors.violet.withValues(alpha: 0.12),
                    side: BorderSide.none, // 테두리 없음. container의 decoration은 Border를 받고, Chip과 버튼은 BorderSide를 받음
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              )
              .toList(), // map이 반환하는 건 Iterable<Widget>이지 List<Widget> 이 아님. Row의 childeren은 후자를 요구해서 변환해야함
        ),
      ],
    );
  }
}