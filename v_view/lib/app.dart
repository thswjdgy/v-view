import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'state/auth/auth_provider.dart';
import 'state/gaze/gaze_provider.dart';
import 'state/history/history_provider.dart';
import 'state/interview/interview_provider.dart';
import 'state/interview/interview_snapshot_provider.dart';
import 'state/report/report_provider.dart';
import 'state/session_setup/session_setup_provider.dart';
import 'state/settings/settings_provider.dart';
import 'theme/app_theme.dart';
import 'ui/auth/login_screen.dart';
import 'ui/onboarding/onboarding_screen.dart';
import 'ui/shell/main_shell.dart';
import 'widgets/responsive_frame.dart';
import 'widgets/v_bot_mascot.dart';

class VViewApp extends StatelessWidget {
  const VViewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'v-view',
      theme: AppTheme.light,
      debugShowCheckedModeBanner: false,
      // 기기 글꼴 크기 설정은 존중하되, 카드·버튼 레이아웃이 깨지지 않게 1.3배로 제한
      // 넓은 화면(웹·PC)에서는 휴대폰 너비 프레임으로 가운데 배치
      builder: (context, child) => ResponsiveFrame(
        child: MediaQuery.withClampedTextScaling(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.3,
          child: child!,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

/// 앱 루트 — 로그인 상태·온보딩 여부에 따라 화면을 바꾼다.
/// 로그인/가입/로그아웃 화면에서 직접 이동하지 않고 여기 한 곳에서만 전환해
/// "로그인했는데 안 넘어감", "로그아웃해도 그대로" 같은 꼬임을 막는다.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final seen = ref.watch(onboardingSeenProvider);

    return authState.when(
      data: (user) {
        if (user != null) return _AccountScope(key: ValueKey(user.uid), uid: user.uid);
        return seen ? const LoginScreen() : const OnboardingScreen();
      },
      loading: () => const _Splash(),
      error: (e, _) => const LoginScreen(),
    );
  }
}

/// 로그인한 계정의 기록 저장소를 연 뒤 메인 화면을 보여 준다.
/// 계정이 바뀌면(로그아웃 후 다른 계정 로그인) 이전 계정의 기록이 보이지 않게
/// 기록을 들고 있는 상태를 모두 새로 만든다.
class _AccountScope extends ConsumerStatefulWidget {
  final String uid;
  const _AccountScope({super.key, required this.uid});

  @override
  ConsumerState<_AccountScope> createState() => _AccountScopeState();
}

class _AccountScopeState extends ConsumerState<_AccountScope> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    await ref.read(accountStorageProvider).use(widget.uid);
    if (!mounted) return;
    ref
      ..invalidate(historyProvider)
      ..invalidate(reportProvider)
      ..invalidate(interviewSnapshotProvider)
      ..invalidate(sessionInputProvider)
      ..invalidate(interviewProvider)
      ..invalidate(gazeProvider);
    setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) => _ready ? const MainShell() : const _Splash();
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.surface,
        body: Center(
          child: VBotMascot(size: 120, mood: VBotMood.happy, animate: true),
        ),
      );
}
