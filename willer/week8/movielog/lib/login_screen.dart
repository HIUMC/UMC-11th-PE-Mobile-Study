import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart'; // SvgPicture 사용 가능
import 'package:go_router/go_router.dart'; // context.push 사용 가능
import 'package:provider/provider.dart'; // context.read, context.watch 사용 가능
import 'package:shared_preferences/shared_preferences.dart'; // 이메일 저장용 일반 저장소

import 'theme/app_text_styles.dart';
import 'view_models/auth_view_model.dart';
import 'widgets/movielog_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _savedEmailKey = 'movielog.saved_email'; // 이메일만 저장. 비밀번호와 토큰은 넣지 않음

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _prefs = SharedPreferencesAsync(); // 민감하지 않은 값이라 일반 저장소를 씀
  late final AuthViewModel _auth; // dispose에서 removeListener를 부르려고 필드로 들고 있음
  bool _saveEmail = false; // 이메일 저장 체크박스 상태

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthViewModel>();
    _auth.addListener(_showSessionExpired); // 화면이 열려 있는 동안 만료되는 경우
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSessionExpired()); // 이미 만료된 상태로 화면이 열리는 경우
    _loadSavedEmail();
  }

  Future<void> _loadSavedEmail() async {
    final saved = await _prefs.getString(_savedEmailKey);
    if (!mounted || saved == null) return;
    setState(() {
      _email.text = saved;
      _saveEmail = true;
    });
  }

  void _showSessionExpired() { // ViewModel은 만료 사실만 들고 있고 Snackbar는 화면이 띄움
    if (!mounted || !_auth.sessionExpired) return;
    _auth.consumeSessionExpired(); // 먼저 꺼서 같은 안내가 반복되지 않게 함
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('로그인이 만료됐어요. 다시 로그인해 주세요.')));
  }

  Future<void> _onLogin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus(); // 키보드를 내림
    final email = _email.text.trim();
    if (_saveEmail) {
      await _prefs.setString(_savedEmailKey, email);
    } else {
      await _prefs.remove(_savedEmailKey); // 체크를 풀면 저장된 이메일도 지움
    }
    await _auth.login(email, _password.text); // 성공하면 status가 signedIn이 되고 Router가 /home으로 보냄
  }

  @override
  void dispose() {
    _auth.removeListener(_showSessionExpired);
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final loading = auth.status == AuthStatus.authenticating;
    final enabled = !loading && !auth.storageCleanupInProgress; // 요청 중이거나 토큰 정리 중이면 입력과 버튼을 막음

    return Scaffold(
      appBar: AppBar(
        title: const Text('로그인', style: AppTextStyles.appBarTitle),
        centerTitle: true,
        automaticallyImplyLeading: false, // 뒤로가기 버튼 없음
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 48),
                Center(child: SvgPicture.asset('assets/logos/movielog_logo.svg', width: 56, height: 56)),
                const SizedBox(height: 24),
                const Text('MovieLog에 로그인', textAlign: TextAlign.center, style: AppTextStyles.titleLarge),
                const SizedBox(height: 32),
                _LoginField(
                  label: '이메일',
                  controller: _email,
                  enabled: enabled,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) => (value?.trim().isEmpty ?? true) ? '이메일을 입력해 주세요.' : null,
                ),
                const SizedBox(height: 24),
                _LoginField(
                  label: '비밀번호',
                  controller: _password,
                  enabled: enabled,
                  obscureText: true,
                  errorText: auth.message, // 로그인 실패 문구를 비밀번호 칸 아래에 표시
                  validator: (value) => (value?.isEmpty ?? true) ? '비밀번호를 입력해 주세요.' : null,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Checkbox(
                      value: _saveEmail,
                      onChanged: enabled ? (value) => setState(() => _saveEmail = value ?? false) : null,
                    ),
                    const Text('이메일 저장', style: AppTextStyles.bodySmall),
                  ],
                ),
                const SizedBox(height: 32),
                MovieLogButton(
                  label: '로그인',
                  width: double.infinity,
                  isLoading: loading, // 요청 중이면 회색 버튼과 인디케이터
                  onPressed: enabled ? _onLogin : null,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('계정이 없나요?', style: AppTextStyles.bodySmall),
                    TextButton(
                      onPressed: enabled ? () => context.push('/register') : null,
                      child: const Text('회원가입', style: AppTextStyles.linkText),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginField extends StatelessWidget { // 라벨과 입력창 한 세트
  const _LoginField({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.errorText,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final String? Function(String?) validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? errorText; // 서버 실패 문구. 있으면 입력창이 빨간 테두리가 됨

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          obscureText: obscureText,
          validator: validator,
          decoration: InputDecoration(
            errorText: errorText,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ],
    );
  }
}
