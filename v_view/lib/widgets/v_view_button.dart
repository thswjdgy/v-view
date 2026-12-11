import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// 버튼 스타일 (designex/DESIGN.md "Components > Buttons")
///
/// - [primary]   : 민트-틸 배경 + 하단 4px "press" 그림자 (메인 CTA)
/// - [secondary] : 코랄 배경 + 하단 4px 그림자 (긴급/강조 액션)
/// - [outline]   : 흰 배경 + 민트-틸 2px 테두리
/// - [ghost]     : 연한 서피스 배경, 테두리 없음 (보조 액션)
enum VViewButtonVariant { primary, secondary, outline, ghost }

// 듀오링고 스타일 3D 버튼
//
// 동작 원리 (designex/stitch_v_view_ai_interview_coach (4)/code.html 참고):
//   기본: Container 하단에 4px 두꺼운 테두리(primaryShadow #00967C) → 입체감
//   누름: translateY(4px) + border-bottom 제거 → 버튼이 눌리는 느낌
//   transition: 80ms ease-in-out (CSS 원본 100ms에서 체감 기준 80ms로 조정)
class VViewButton extends StatefulWidget {
  const VViewButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leadingIcon,
    this.isLoading = false,
    this.variant = VViewButtonVariant.primary,
    this.height = 56,
    this.fontSize = 18,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;

  /// 라벨 뒤에 붙는 아이콘 (예: 화살표)
  final Widget? icon;

  /// 라벨 앞에 붙는 아이콘 (예: 재생, 마이크)
  final IconData? leadingIcon;
  final bool isLoading;
  final VViewButtonVariant variant;
  final double height;
  final double fontSize;

  /// true 면 가로로 꽉 채운다.
  final bool expanded;

  @override
  State<VViewButton> createState() => _VViewButtonState();
}

class _VViewButtonState extends State<VViewButton> {
  bool _pressed = false;

  bool get _disabled => widget.onPressed == null || widget.isLoading;
  bool get _has3d =>
      widget.variant == VViewButtonVariant.primary ||
      widget.variant == VViewButtonVariant.secondary;

  void _onTapDown(TapDownDetails _) {
    if (_disabled) return;
    setState(() => _pressed = true);
  }

  void _onTapUp(TapUpDetails _) {
    if (!_pressed) return;
    setState(() => _pressed = false);
    widget.onPressed?.call();
  }

  void _onTapCancel() => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    final disabled = _disabled;

    final (
      Color bg,
      Color fg,
      Color shadow,
      BoxBorder? border,
    ) = switch (widget.variant) {
      VViewButtonVariant.primary => (
        disabled ? AppColors.surfaceContainerHigh : AppColors.primaryContainer,
        disabled ? AppColors.onSurfaceVariant : AppColors.onPrimaryContainer,
        disabled ? AppColors.outlineVariant : AppColors.primaryShadow,
        null,
      ),
      VViewButtonVariant.secondary => (
        disabled
            ? AppColors.surfaceContainerHigh
            : AppColors.secondaryContainer,
        disabled ? AppColors.onSurfaceVariant : Colors.white,
        disabled ? AppColors.outlineVariant : AppColors.secondaryShadow,
        null,
      ),
      VViewButtonVariant.outline => (
        AppColors.surfaceContainerLowest,
        disabled ? AppColors.onSurfaceVariant : AppColors.primary,
        Colors.transparent,
        Border.all(
          color: disabled
              ? AppColors.outlineVariant
              : AppColors.primaryContainer,
          width: 2,
        ),
      ),
      VViewButtonVariant.ghost => (
        AppColors.surfaceContainerLow,
        disabled ? AppColors.onSurfaceVariant : AppColors.onSurface,
        Colors.transparent,
        null,
      ),
    };

    // 눌린 상태: 4px 아래로 내려가고 하단 그림자 사라짐
    final shadowWidth = _has3d ? (_pressed ? 0.0 : 4.0) : 0.0;
    final topOffset = _has3d ? (_pressed ? 4.0 : 0.0) : 0.0;

    return Semantics(
      button: true,
      enabled: !disabled,
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          curve: Curves.easeInOut,
          width: widget.expanded ? double.infinity : null,
          height: widget.height + shadowWidth, // 눌리면 전체 높이도 줄어들어 자연스럽게
          margin: EdgeInsets.only(top: topOffset),
          // 작은 버튼(높이 48 이하)은 좌우 여백을 줄여 라벨이 잘리지 않게
          padding: EdgeInsets.symmetric(
            horizontal: widget.height <= 48 ? 14 : 20,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            // 눌린 상태(두께 0)에서는 테두리를 아예 없앤다. 두께 0 테두리 + 둥근 모서리는
            // hairline border 오류가 난다 (포트폴리오 VV-02, AGENTS.md 금지 패턴).
            border: _has3d
                ? (shadowWidth == 0
                    ? null
                    : Border(bottom: BorderSide(color: shadow, width: shadowWidth)))
                : border,
          ),
          // Container 에 alignment 를 주면 부모 폭만큼 늘어나므로,
          // expanded=false 일 때는 내용 폭에 맞춘다
          alignment: widget.expanded ? Alignment.center : null,
          child: widget.expanded
              ? _buildContent(fg)
              : Center(widthFactor: 1, child: _buildContent(fg)),
        ),
      ),
    );
  }

  Widget _buildContent(Color fg) {
    if (widget.isLoading) {
      return SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
      );
    }

    final textWidget = Text(
      widget.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: GoogleFonts.plusJakartaSans(
        fontSize: widget.fontSize,
        fontWeight: FontWeight.w700,
        color: fg,
        letterSpacing: 0,
        height: 1,
      ),
    );

    if (widget.icon == null && widget.leadingIcon == null) return textWidget;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.leadingIcon != null) ...[
          Icon(widget.leadingIcon, color: fg, size: widget.fontSize + 4),
          const SizedBox(width: 8),
        ],
        Flexible(child: textWidget),
        if (widget.icon != null) ...[
          const SizedBox(width: 8),
          IconTheme(
            data: IconThemeData(color: fg, size: widget.fontSize + 2),
            child: widget.icon!,
          ),
        ],
      ],
    );
  }
}
