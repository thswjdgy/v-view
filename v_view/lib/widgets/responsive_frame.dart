import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 넓은 화면(웹·태블릿·PC 브라우저)에서는 앱을 휴대폰 너비 프레임으로 가운데에 둔다.
///
/// 모바일 기준으로 설계한 화면이 1440px 로 늘어나면 버튼·카드가 화면 끝까지 퍼져
/// 읽기 어렵다. 600px 이상이면 폭 [appWidth] 의 프레임을 띄우고, 안쪽 화면에는
/// 프레임 크기를 MediaQuery 로 알려 줘 레이아웃이 휴대폰과 똑같이 계산되게 한다.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({super.key, required this.child});

  final Widget child;

  /// 이 너비 이상이면 프레임으로 감싼다
  static const breakpoint = 600.0;

  /// 프레임 안 앱 너비 (일반 휴대폰 390~430 사이)
  static const appWidth = 430.0;

  /// 프레임 최대 높이 (큰 휴대폰 932) — 이보다 크면 위아래 여백을 둔다
  static const maxAppHeight = 932.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    if (size.width < breakpoint) return child;

    // 세로가 넉넉하면 둥근 휴대폰 카드처럼, 낮으면 위아래를 꽉 채운다
    const outerGap = 24.0;
    final floating = size.height >= 720;
    final height = floating
        ? math.min(size.height - outerGap * 2, maxAppHeight)
        : size.height;

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE6FBF6), AppColors.surfaceContainer],
        ),
      ),
      child: Center(
        child: Container(
          width: appWidth,
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(floating ? 28 : 0),
            boxShadow: const [
              BoxShadow(color: Color(0x1F1A2238), blurRadius: 40, offset: Offset(0, 16)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: MediaQuery(
            data: mq.copyWith(
              size: Size(appWidth, height),
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
