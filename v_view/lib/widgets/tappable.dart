import 'package:flutter/material.dart';

/// 직접 그린 버튼(칩·선택 버튼·아이콘 버튼)용 탭 영역.
/// GestureDetector 만 쓰면 화면 낭독기가 버튼인 줄 모르므로 버튼·선택 상태·이름을 함께 알린다.
class Tappable extends StatelessWidget {
  const Tappable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
  });

  final VoidCallback? onTap;
  final Widget child;

  /// 화면 낭독기에 읽힐 이름 (없으면 안쪽 글자를 읽는다)
  final String? label;

  /// 여러 개 중 하나를 고르는 버튼이면 선택 여부
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: child,
      ),
    );
  }
}
