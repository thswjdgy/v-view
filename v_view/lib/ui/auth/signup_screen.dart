import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/auth/auth_validator.dart';
import '../../state/auth/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/labeled_field.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _pwConfirmCtrl = TextEditingController();
  bool _obscure = true;
  String? _localError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    _pwConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _signup() async {
    FocusScope.of(context).unfocus();
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final error = AuthValidator.signup(
      name: name,
      email: email,
      password: _pwCtrl.text,
      passwordConfirm: _pwConfirmCtrl.text,
    );
    setState(() => _localError = error);
    if (error != null) return;
    await ref
        .read(authNotifierProvider.notifier)
        .signUp(email, _pwCtrl.text, name);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authNotifierProvider);
    final isLoading = state.status == AuthStatus.loading;
    final error = _localError ?? state.errorMessage;

    // 가입되면 로그인 상태가 되므로, 이 화면을 닫아 루트(AuthGate)의 메인 화면을 보여준다.
    ref.listen(authNotifierProvider, (_, next) {
      if (next.status == AuthStatus.success) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('회원가입')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const VBotMascot(size: 64, mood: VBotMood.cheering),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '반가워요!\n면접 준비, 같이 시작해요',
                    style: context.text.headlineMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            LabeledField(
              label: '이름',
              hint: '홍길동',
              controller: _nameCtrl,
              prefixIcon: Icons.person_outline_rounded,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: '이메일',
              hint: 'you@example.com',
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              prefixIcon: Icons.mail_outline_rounded,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: '비밀번호',
              hint: '6자 이상',
              controller: _pwCtrl,
              obscureText: _obscure,
              prefixIcon: Icons.lock_outline_rounded,
              textInputAction: TextInputAction.next,
              suffixIcon: IconButton(
                icon: Icon(_obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: '비밀번호 확인',
              hint: '한 번 더 입력',
              controller: _pwConfirmCtrl,
              obscureText: _obscure,
              prefixIcon: Icons.lock_outline_rounded,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!isLoading) _signup();
              },
            ),
            if (error != null) ...[
              const SizedBox(height: 14),
              VViewBanner(
                tone: BannerTone.error,
                icon: Icons.error_outline_rounded,
                child: Text(error),
              ),
            ],
            const SizedBox(height: 24),
            VViewButton(
              label: '회원가입',
              isLoading: isLoading,
              onPressed: isLoading ? null : _signup,
            ),
          ],
        ),
      ),
    );
  }
}
