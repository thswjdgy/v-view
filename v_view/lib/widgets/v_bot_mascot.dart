import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// V-Bot 마스코트의 감정 상태 (designex/DESIGN.md "The Mascot: V-Bot")
///
/// - [happy]     : 기본 — 웃는 눈
/// - [cheering]  : 한 팔을 들고 응원 ("화이팅!") — 세션 완료/홈 CTA
/// - [attentive] : 클립보드를 들고 경청 — 모의 면접 중
/// - [thinking]  : 눈을 굴리며 생각 중 — 질문/피드백 생성 중
enum VBotMood { happy, cheering, attentive, thinking }

/// CustomPaint 로 그린 V-Bot 마스코트.
///
/// 디자인 시스템 규칙에 따라 몸통은 민트-틸(primaryContainer), 포인트는 코랄
/// (secondaryContainer) 나비넥타이를 사용한다. 외부 이미지 에셋 없이 어떤 크기로도
/// 선명하게 렌더링된다.
class VBotMascot extends StatefulWidget {
  const VBotMascot({
    super.key,
    this.size = 120,
    this.mood = VBotMood.happy,
    this.showBody = true,
    this.animate = false,
  });

  /// 전체 폭(px). 높이는 [showBody] 여부에 따라 자동 계산.
  final double size;
  final VBotMood mood;

  /// false 이면 머리만 그린다 (아바타용).
  final bool showBody;

  /// true 이면 위아래로 살짝 떠다니는 애니메이션.
  final bool animate;

  @override
  State<VBotMascot> createState() => _VBotMascotState();
}

class _VBotMascotState extends State<VBotMascot>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aspect = widget.showBody ? 1.2 : 0.95;
    final painter = CustomPaint(
      size: Size(widget.size, widget.size * aspect),
      painter: _VBotPainter(mood: widget.mood, showBody: widget.showBody),
    );

    final ctrl = _ctrl;
    if (ctrl == null) return painter;

    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, child) {
        final dy = -6 * Curves.easeInOut.transform(ctrl.value);
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
      child: painter,
    );
  }
}

class _VBotPainter extends CustomPainter {
  final VBotMood mood;
  final bool showBody;

  const _VBotPainter({required this.mood, required this.showBody});

  // 기준 좌표계: 가로 100, 세로 120 (머리만일 때 95)
  static const _body = AppColors.primaryContainer; // #00C9A7
  static const _bodyDark = AppColors.primaryShadow; // #00967C
  static const _highlight = AppColors.primaryFixed; // #5FFBD6
  static const _navy = AppColors.onSurface; // #131B30
  static const _coral = AppColors.secondaryContainer; // #FF6B6B
  static const _coralDark = AppColors.secondaryShadow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    canvas.save();
    canvas.scale(s, s);

    final fill = Paint()..style = PaintingStyle.fill;

    // ── 바닥 그림자 ──
    final shadowY = showBody ? 116.0 : 86.0;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(50, shadowY), width: 54, height: 8),
      fill..color = _navy.withValues(alpha: 0.08),
    );

    if (showBody) _paintBody(canvas, fill);
    _paintHead(canvas, fill);

    canvas.restore();
  }

  void _paintHead(Canvas canvas, Paint fill) {
    // 안테나
    canvas.drawLine(
      const Offset(50, 14),
      const Offset(50, 6),
      Paint()
        ..color = _bodyDark
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(50, 5), 4, fill..color = _coral);

    // 귀 (양쪽 디스크)
    canvas.drawCircle(const Offset(21, 40), 7, fill..color = _bodyDark);
    canvas.drawCircle(const Offset(79, 40), 7, fill..color = _bodyDark);

    // 머리 (알약형)
    final head = RRect.fromRectAndRadius(
      const Rect.fromLTWH(22, 14, 56, 52),
      const Radius.circular(24),
    );
    canvas.drawRRect(head, fill..color = _body);
    // 하이라이트
    canvas.drawOval(
      const Rect.fromLTWH(30, 18, 22, 12),
      fill..color = _highlight.withValues(alpha: 0.35),
    );

    // 눈 소켓
    canvas.drawCircle(const Offset(39, 40), 9, fill..color = _navy);
    canvas.drawCircle(const Offset(61, 40), 9, fill..color = _navy);

    _paintEyes(canvas);

    // 입
    final mouth = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    if (mood == VBotMood.thinking) {
      canvas.drawLine(const Offset(46, 56), const Offset(54, 56), mouth);
    } else {
      canvas.drawArc(
        const Rect.fromLTWH(44, 50, 12, 8),
        0.15 * math.pi,
        0.7 * math.pi,
        false,
        mouth,
      );
    }
  }

  void _paintEyes(Canvas canvas) {
    final glow = Paint()..color = _highlight;
    final stroke = Paint()
      ..color = _highlight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    switch (mood) {
      case VBotMood.happy:
      case VBotMood.cheering:
        // 웃는 눈 (∩ 모양)
        for (final cx in [39.0, 61.0]) {
          canvas.drawArc(
            Rect.fromCenter(center: Offset(cx, 42), width: 10, height: 9),
            math.pi,
            math.pi,
            false,
            stroke,
          );
        }
      case VBotMood.attentive:
        // 또렷한 사각 디지털 눈
        for (final cx in [39.0, 61.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx, 40), width: 7, height: 7),
              const Radius.circular(1.5),
            ),
            glow,
          );
        }
      case VBotMood.thinking:
        // 위쪽을 바라보는 눈 + 생각 점 3개
        for (final cx in [39.0, 61.0]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx + 2, 37.5), width: 6, height: 6),
              const Radius.circular(1.5),
            ),
            glow,
          );
        }
        final dot = Paint()..color = _coral;
        canvas.drawCircle(const Offset(84, 22), 2, dot);
        canvas.drawCircle(const Offset(90, 15), 3, dot);
        canvas.drawCircle(const Offset(97, 7), 4, dot);
    }
  }

  void _paintBody(Canvas canvas, Paint fill) {
    // 다리
    for (final cx in [42.0, 58.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, 108), width: 10, height: 12),
          const Radius.circular(4),
        ),
        fill..color = _bodyDark,
      );
    }

    // 팔
    final arm = Paint()
      ..color = _body
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    // 왼팔 (항상 내려감)
    canvas.drawLine(const Offset(30, 80), const Offset(20, 96), arm);
    // 오른팔
    switch (mood) {
      case VBotMood.cheering:
        canvas.drawLine(const Offset(70, 80), const Offset(84, 62), arm);
        // 손 (주먹)
        canvas.drawCircle(const Offset(85, 60), 5, fill..color = _bodyDark);
      case VBotMood.attentive:
        canvas.drawLine(const Offset(70, 80), const Offset(82, 90), arm);
        _paintClipboard(canvas, fill);
      case VBotMood.happy:
      case VBotMood.thinking:
        canvas.drawLine(const Offset(70, 80), const Offset(80, 96), arm);
    }

    // 몸통 (알약형, 흰색 + 민트 테두리)
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(29, 66, 42, 42),
      const Radius.circular(18),
    );
    canvas.drawRRect(body, fill..color = Colors.white);
    canvas.drawRRect(
      body,
      Paint()
        ..color = _body
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // 가슴 패널 (네이비) + 민트 체크 "v"
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(39, 80, 22, 14),
        const Radius.circular(4),
      ),
      fill..color = _navy,
    );
    canvas.drawPath(
      Path()
        ..moveTo(44, 87)
        ..lineTo(48.5, 91)
        ..lineTo(56, 83),
      Paint()
        ..color = _highlight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 나비넥타이 (코랄)
    final bow = Path()
      ..moveTo(50, 70)
      ..lineTo(40, 65)
      ..lineTo(40, 75)
      ..close()
      ..moveTo(50, 70)
      ..lineTo(60, 65)
      ..lineTo(60, 75)
      ..close();
    canvas.drawPath(bow, fill..color = _coral);
    canvas.drawCircle(const Offset(50, 70), 2.5, fill..color = _coralDark);
  }

  void _paintClipboard(Canvas canvas, Paint fill) {
    final board = RRect.fromRectAndRadius(
      const Rect.fromLTWH(76, 78, 18, 24),
      const Radius.circular(3),
    );
    canvas.drawRRect(board, fill..color = Colors.white);
    canvas.drawRRect(
      board,
      Paint()
        ..color = _navy.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(82, 76, 6, 4),
        const Radius.circular(1),
      ),
      fill..color = _coral,
    );
    final line = Paint()
      ..color = _navy.withValues(alpha: 0.35)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final y in [85.0, 90.0, 95.0]) {
      canvas.drawLine(Offset(79, y), Offset(91, y), line);
    }
  }

  @override
  bool shouldRepaint(_VBotPainter old) =>
      old.mood != mood || old.showBody != showBody;
}
