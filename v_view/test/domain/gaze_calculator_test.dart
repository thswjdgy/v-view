import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/domain/gaze/gaze_calculator.dart';
import 'package:v_view/domain/gaze/gaze_frame.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';

/// 포트폴리오 4페이지 "1초 규칙" 예시를 그대로 재현한다.
/// 15초 동안 0.1초마다 한 프레임, 화면을 벗어난 구간 4개:
///   0.5초(세지 않음) · 1.4초(+1) · 0.4초(세지 않음) · 1.2초(+1)
List<GazeFrame> _portfolioTimeline() {
  final t0 = DateTime(2026, 6, 1, 10);
  const away = [(2.0, 2.5), (4.0, 5.4), (7.0, 7.4), (10.0, 11.2)];
  bool isAway(double s) => away.any((r) => s >= r.$1 - 1e-9 && s < r.$2 - 1e-9);
  return [
    for (var i = 0; i < 150; i++)
      GazeFrame(
        isGazing: !isAway(i / 10),
        faceDetected: true,
        timestamp: t0.add(Duration(milliseconds: i * 100)),
      ),
  ];
}

void main() {
  test('포트폴리오 예시 — 15초 중 11.5초 응시 → 응시율 77%, 시선 분산 2회', () {
    final m = GazeCalculator.computeMetrics(_portfolioTimeline());
    expect(m.gazeRate.round(), 77);
    expect(m.distractionCount, 2); // 0.5초·0.4초는 1초 미만이라 제외
    expect(m.totalDistractionSeconds, closeTo(2.6, 0.001)); // 1.4 + 1.2
    expect(m.maxDistractionSeconds, closeTo(1.4, 0.001));
    expect(m.quality, GazeQuality.normal);
  });

  test('얼굴이 안 잡힌 프레임은 분산으로 세지 않는다', () {
    final t0 = DateTime(2026);
    final frames = [
      for (var i = 0; i < 30; i++)
        GazeFrame(
          isGazing: false,
          faceDetected: i >= 25, // 앞 2.5초는 얼굴 미검출, 마지막 0.5초만 이탈
          timestamp: t0.add(Duration(milliseconds: i * 100)),
        ),
    ];
    final m = GazeCalculator.computeMetrics(frames);
    expect(m.distractionCount, 0);
    expect(m.quality, GazeQuality.unavailable); // 감지율 17% → 측정 불가
  });
}
