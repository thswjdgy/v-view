import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class VViewNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const VViewNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// 하단 네비게이션 — 활성 탭은 코랄 알약 배경 + 네이비 아이콘
/// (designex/stitch_v_view_ai_interview_coach (1)/screen.png 참고)
class VViewBottomNav extends StatelessWidget {
  const VViewBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<VViewNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(
          top: BorderSide(color: AppColors.surfaceContainerHigh, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final active = i == currentIndex;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: active,
                  label: item.label,
                  child: GestureDetector(
                    onTap: () => onTap(i),
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOut,
                          width: active ? 64 : 48,
                          height: 32,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.secondaryContainer
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Icon(
                            active ? item.activeIcon : item.icon,
                            size: 22,
                            color: active
                                ? AppColors.onSurface
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          style: context.text.labelSmall?.copyWith(
                            fontWeight:
                                active ? FontWeight.w800 : FontWeight.w600,
                            color: active
                                ? AppColors.onSurface
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
