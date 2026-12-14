import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/data/remote/gaze/gaze_analyzer.dart';
import 'package:v_view/domain/gaze/gaze_calculator.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';
import 'package:v_view/state/gaze/gaze_provider.dart';

/// 정면 기준 두 눈 꼬리(간격 100px)를 yaw·roll 만큼 돌린 좌표 [x1,y1,z1,x2,y2,z2]
List<double> _eyes({double yawDeg = 0, double rollDeg = 0}) {
  final y = yawDeg * math.pi / 180, r = rollDeg * math.pi / 180;
  // 반쪽 벡터 (50, 0, 0) 을 roll(z축) → yaw(y축) 순으로 회전
  final hx = 50 * math.cos(r) * math.cos(y);
  final hy = 50 * math.sin(r);
  final hz = 50 * math.cos(r) * math.sin(y);
  return [200 - hx, 150 - hy, -hz, 200 + hx, 150 + hy, hz];
}

void main() {
  group('웹 시선 — 눈꼬리 좌표로 얼굴 방향 계산', () {
    test('정면이면 0도', () {
      final p = GazeCalculator.poseFromEyeCorners(_eyes());
      expect(p.yaw, closeTo(0, 0.01));
      expect(p.roll, closeTo(0, 0.01));
    });

    test('고개를 돌리거나 기울인 각을 되찾는다', () {
      expect(GazeCalculator.poseFromEyeCorners(_eyes(yawDeg: 30)).yaw, closeTo(30, 0.01));
      expect(GazeCalculator.poseFromEyeCorners(_eyes(yawDeg: -20)).yaw, closeTo(-20, 0.01));
      expect(GazeCalculator.poseFromEyeCorners(_eyes(rollDeg: 10)).roll, closeTo(10, 0.01));
    });

    test('좌우 반전된 사진이어도 크기는 같다', () {
      final e = _eyes(yawDeg: 25, rollDeg: 8);
      final mirrored = [400 - e[0], e[1], e[2], 400 - e[3], e[4], e[5]];
      final a = GazeCalculator.poseFromEyeCorners(e);
      final b = GazeCalculator.poseFromEyeCorners(mirrored);
      expect(b.yaw.abs(), closeTo(a.yaw.abs(), 0.01));
      expect(b.roll.abs(), closeTo(a.roll.abs(), 0.01));
    });

    test('15도 안쪽만 화면을 보는 것으로 본다 (모바일 ML Kit 와 같은 기준)', () {
      expect(GazeCalculator.isFacingCamera(yaw: 10, roll: -5), isTrue);
      expect(GazeCalculator.isFacingCamera(yaw: 20, roll: 0), isFalse);
      expect(GazeCalculator.isFacingCamera(yaw: 0, roll: -16), isFalse);
    });
  });

  group('웹 시선 — 감지 도구를 못 쓰면', () {
    test('측정 불가로 표시하고 더 시도하지 않는다', () async {
      // 테스트(VM)에는 브라우저가 없어 웹 감지 도구가 예외를 던진다
      final notifier = GazeNotifier(GazeAnalyzer())..start();
      var captures = 0;
      Future<String> capture() async {
        captures++;
        return 'blob:fake';
      }

      await notifier.processWebImage(capture);
      expect(notifier.state.detectorUnavailable, isTrue);
      expect(notifier.state.frames, isEmpty);

      await notifier.processWebImage(capture);
      expect(captures, 1); // 사진을 더 찍지 않는다

      notifier.stop();
      expect(notifier.state.latestMetrics!.quality, GazeQuality.unavailable);
    });

    test('사진 한 장 실패는 건너뛰고 측정은 계속한다', () async {
      final notifier = GazeNotifier(GazeAnalyzer())..start();
      await notifier.processWebImage(() async => throw StateError('camera busy'));
      expect(notifier.state.detectorUnavailable, isFalse);
    });
  });
}
