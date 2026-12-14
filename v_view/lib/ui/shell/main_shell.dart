import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/v_view_bottom_nav.dart';
import '../history/history_list_screen.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../session_setup/session_setup_screen.dart';

/// 로그인 후 메인 셸 — 하단 탭(홈 / 연습 / 기록 / 마이).
/// "연습"은 탭 전환이 아니라 세션 설정 플로우를 바로 띄운다.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  static const _tabHome = 0;
  static const _tabPractice = 1;
  static const _tabHistory = 2;
  static const _tabProfile = 3;

  int _navIndex = _tabHome;

  /// 탭마다 스크롤 위치 — 탭을 바꾸거나 연습을 마치고 돌아오면 맨 위부터 보여 준다
  final _scrollControllers = List.generate(3, (_) => ScrollController());

  @override
  void dispose() {
    for (final c in _scrollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _scrollToTop({bool animate = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _scrollControllers[_stackIndex];
      if (!mounted || !c.hasClients) return;
      animate
          ? c.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic)
          : c.jumpTo(0);
    });
  }

  void _showTab(int index) {
    // 지금 탭을 다시 누르면 부드럽게, 다른 탭으로 바꾸면 바로 맨 위로
    final same = index == _navIndex;
    setState(() => _navIndex = index);
    _scrollToTop(animate: same);
  }

  static const _items = [
    VViewNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: '홈'),
    VViewNavItem(icon: Icons.mic_none_rounded, activeIcon: Icons.mic_rounded, label: '연습'),
    VViewNavItem(icon: Icons.history_rounded, activeIcon: Icons.history_rounded, label: '기록'),
    VViewNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: '마이'),
  ];

  // 연습을 마치고(또는 그만두고) 돌아오면 지금 탭을 맨 위부터 보여 준다
  void _startPractice() => startNewSession(context).then((_) => _scrollToTop());

  void _onNavTap(int index) {
    if (index == _tabPractice) {
      _startPractice();
      return;
    }
    _showTab(index);
  }

  int get _stackIndex => switch (_navIndex) {
        _tabHistory => 1,
        _tabProfile => 2,
        _ => 0,
      };

  /// 탭 화면의 세로 스크롤이 이 컨트롤러를 쓰게 한다 (웹·데스크톱에서도)
  Widget _tabScroll(int i, Widget child) => PrimaryScrollController(
        controller: _scrollControllers[i],
        automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _stackIndex,
        children: [
          HomeScreen(
            onStartPractice: _startPractice,
            onViewAllHistory: () => _showTab(_tabHistory),
            onOpenProfile: () => _showTab(_tabProfile),
          ),
          const HistoryListScreen(),
          const ProfileScreen(),
        ].indexed.map((e) => _tabScroll(e.$1, e.$2)).toList(),
      ),
      bottomNavigationBar: VViewBottomNav(
        items: _items,
        currentIndex: _navIndex,
        onTap: _onNavTap,
      ),
    );
  }
}
