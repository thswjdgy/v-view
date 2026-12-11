import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'tappable.dart';

/// 기본 카드 컨테이너 — 흰 배경, 16px(기본)/24px(대형 섹션) 모서리,
/// Level 1 Tactile Shadow (Y:4, Blur:12, Opacity:5%).
class VViewCard extends StatelessWidget {
  const VViewCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 16,
    this.color = AppColors.surfaceContainerLowest,
    this.borderColor = AppColors.surfaceContainer,
    this.onTap,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: borderColor == null ? null : Border.all(color: borderColor!),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? body
          : Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(radius),
                child: body,
              ),
            ),
    );
  }
}

/// 섹션 제목 + 우측 액션 (예: "최근 연습 기록   전체보기 >")
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            title,
            style: context.text.headlineSmall,
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel!),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ],
            ),
          ),
      ],
    );
  }
}

/// 알약형 태그/칩. [selected] 이면 민트-틸로 채워진다.
class VViewChip extends StatelessWidget {
  const VViewChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.textColor,
    this.selected = false,
    this.onTap,
    this.dense = false,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? textColor;
  final bool selected;
  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final bg = color ??
        (selected ? AppColors.primaryContainer : AppColors.surfaceContainerLow);
    final fg = textColor ??
        (selected ? AppColors.onPrimaryContainer : AppColors.onSurfaceVariant);

    final chip = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 10 : 14,
        vertical: dense ? 4 : 8,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 13 : 16, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (dense ? context.text.labelMedium : context.text.titleSmall)
                  ?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return chip;
    return Tappable(onTap: onTap, selected: selected, child: chip);
  }
}

/// 안내 배너 (팁/경고). [tone] 에 따라 민트/주황/코랄.
enum BannerTone { info, warning, error }

class VViewBanner extends StatelessWidget {
  const VViewBanner({
    super.key,
    required this.child,
    this.icon = Icons.info_outline_rounded,
    this.tone = BannerTone.info,
    this.margin,
  });

  final Widget child;
  final IconData icon;
  final BannerTone tone;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final accent = switch (tone) {
      BannerTone.info => AppColors.primary,
      BannerTone.warning => AppColors.warning,
      BannerTone.error => AppColors.error,
    };
    final bg = switch (tone) {
      BannerTone.info => AppColors.surfaceContainerLow,
      BannerTone.warning => AppColors.warning.withValues(alpha: 0.12),
      BannerTone.error => AppColors.errorContainer,
    };
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: DefaultTextStyle(
              style: context.text.bodyMedium!,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}
