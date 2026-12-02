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

  static const _items = [
    VViewNavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: '홈'),
    VViewNavItem(icon: Icons.mic_none_rounded, activeIcon: Icons.mic_rounded, label: '연습'),
    VViewNavItem(icon: Icons.history_rounded, activeIcon: Icons.history_rounded, label: '기록'),
    VViewNavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: '마이'),
  ];

  void _startPractice() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SessionSetupScreen()),
    );
  }

  void _onNavTap(int index) {
    if (index == _tabPractice) {
      _startPractice();
      return;
    }
    setState(() => _navIndex = index);
  }

  int get _stackIndex => switch (_navIndex) {
        _tabHistory => 1,
        _tabProfile => 2,
        _ => 0,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _stackIndex,
        children: [
          HomeScreen(
            onStartPractice: _startPractice,
            onViewAllHistory: () => setState(() => _navIndex = _tabHistory),
            onOpenProfile: () => setState(() => _navIndex = _tabProfile),
          ),
          const HistoryListScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: VViewBottomNav(
        items: _items,
        currentIndex: _navIndex,
        onTap: _onNavTap,
      ),
    );
  }
}
