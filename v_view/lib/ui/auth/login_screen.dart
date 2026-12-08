import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/auth/local_auth_service.dart';
import '../../demo/demo_mode.dart';
import '../../domain/auth/auth_validator.dart';
import '../../state/auth/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/keep_all_text.dart';
import '../../widgets/labeled_field.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';
import 'signup_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _obscure = true;
  String? _localError;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authNotifierProvider.notifier).clearError());
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    final error = AuthValidator.login(_emailCtrl.text, _pwCtrl.text);
    setState(() => _localError = error);
    if (error != null) return;
    // 성공하면 앱 루트(AuthGate)가 로그인 상태를 보고 메인 화면으로 바꾼다.
    await ref
        .read(authNotifierProvider.notifier)
        .signIn(_emailCtrl.text.trim(), _pwCtrl.text);
  }

  /// 로컬 모드: 예시 기록이 든 체험 계정으로 바로 들어간다
  Future<void> _loginSample() async {
    FocusScope.of(context).unfocus();
    setState(() => _localError = null);
    await ref.read(authNotifierProvider.notifier).signIn(
        LocalAuthService.sampleEmail, LocalAuthService.samplePassword);
  }

  /// 비밀번호 재설정 메일 보내기 (InterviewAI 앱의 비밀번호 찾기를 옮김)
  Future<void> _openPasswordReset() async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => _PasswordResetDialog(initialEmail: _emailCtrl.text.trim()),
    );
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('재설정 메일을 보냈어요. 메일함(스팸함 포함)을 확인해 주세요.')),
      );
    }
  }

  Future<void> _openSignup() async {
    setState(() => _localError = null);
    ref.read(authNotifierProvider.notifier).clearError();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SignupScreen()),
    );
    if (mounted) ref.read(authNotifierProvider.notifier).clearError();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authNotifierProvider);
    final isLoading = state.status == AuthStatus.loading;
    final error = _localError ?? state.errorMessage;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl, AppSpacing.xxxl, AppSpacing.xl, AppSpacing.xxxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: VBotMascot(size: 120, mood: VBotMood.happy, animate: true),
              ),
              const SizedBox(height: 12),
              Text(
                'v-view',
                textAlign: TextAlign.center,
                style: context.text.displayMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'AI 면접 코치와 함께 실전처럼 연습해요',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
              ),
              if (kDemoMode) ...[
                const SizedBox(height: 20),
                VViewBanner(
                  icon: Icons.computer_rounded,
                  child: KeepAllText(
                    '로컬 모드 — 이 PC 브라우저에만 저장되는 계정이에요. 처음이면 회원가입부터 해 주세요.',
                    style: context.text.bodySmall?.copyWith(color: AppColors.onSurface),
                  ),
                ),
              ],
              const SizedBox(height: 32),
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
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) {
                  if (!isLoading) _login();
                },
                suffixIcon: IconButton(
                  icon: Icon(_obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              // 로컬 계정은 메일을 보낼 수 없어 비밀번호 찾기를 숨긴다
              if (!kDemoMode)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isLoading ? null : _openPasswordReset,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.onSurfaceVariant,
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    ),
                    child: const Text('비밀번호를 잊으셨나요?'),
                  ),
                ),
              if (error != null) ...[
                const SizedBox(height: 6),
                VViewBanner(
                  tone: BannerTone.error,
                  icon: Icons.error_outline_rounded,
                  child: Text(error),
                ),
              ],
              const SizedBox(height: 24),
              VViewButton(
                label: '로그인',
                isLoading: isLoading,
                onPressed: isLoading ? null : _login,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: isLoading ? null : _openSignup,
                child: const Text('계정이 없으신가요? 회원가입'),
              ),
              if (kDemoMode) ...[
                const SizedBox(height: 20),
                VViewButton(
                  label: '체험 계정으로 둘러보기',
                  leadingIcon: Icons.play_circle_outline_rounded,
                  variant: VViewButtonVariant.outline,
                  onPressed: isLoading ? null : _loginSample,
                ),
                const SizedBox(height: 8),
                Text(
                  '예시 연습 기록 4개가 들어 있어요 · ${LocalAuthService.sampleEmail}',
                  textAlign: TextAlign.center,
                  style: context.text.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordResetDialog extends ConsumerStatefulWidget {
  final String initialEmail;
  const _PasswordResetDialog({required this.initialEmail});

  @override
  ConsumerState<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends ConsumerState<_PasswordResetDialog> {
  late final _ctrl = TextEditingController(text: widget.initialEmail);
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _ctrl.text.trim();
    final invalid = AuthValidator.login(email, 'x');
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(authNotifierProvider.notifier).sendPasswordReset(email);
      if (mounted) Navigator.pop(context, true);
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('비밀번호 찾기'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '가입한 이메일로 비밀번호 재설정 링크를 보내드려요.',
            style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            onSubmitted: (_) => _sending ? null : _send(),
            decoration: const InputDecoration(
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: context.text.bodySmall?.copyWith(color: AppColors.error)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.pop(context, false),
          child: const Text('취소'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _sending ? null : _send,
          child: _sending
              ? const SizedBox(
                  width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('메일 보내기'),
        ),
      ],
    );
  }
}
