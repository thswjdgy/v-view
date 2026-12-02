import 'gaze_frame.dart';
import 'gaze_metrics.dart';

/// 시선 지표 계산 (순수 함수 — ML Kit·Flutter 없이 테스트 가능).
///
/// - 응시율 = 응시로 판정된 프레임 수 / 전체 측정 프레임 수 × 100
/// - 시선 분산 = 얼굴은 보이는데 화면을 보지 않는 상태가 **연속 1초 이상**일 때만 1회 ("1초 규칙")
/// - 얼굴이 아예 안 잡힌 프레임은 분산으로 세지 않는다 (카메라가 놓친 걸 사용자 실수로 기록하지 않기 위해)
/// - 얼굴 감지율 60% 미만이면 참고용, 30% 미만이면 측정 불가
abstract final class GazeCalculator {
  static const _distractionThresholdMs = 1000; // 기준: 1초

  static GazeMetrics computeMetrics(List<GazeFrame> frames) {
    if (frames.isEmpty) return GazeMetrics.empty;

    final total = frames.length;
    final gazeCount = frames.where((f) => f.isGazing).length;
    final faceDetectedCount = frames.where((f) => f.faceDetected).length;

    final gazeRate = total > 0 ? (gazeCount / total) * 100 : 0.0;

    final quality = _assessQuality(faceDetectedCount, total);

    final distractionStats = _computeDistractionStats(frames);

    return GazeMetrics(
      gazeRate: gazeRate,
      distractionCount: distractionStats.$1,
      totalDistractionSeconds: distractionStats.$2,
      maxDistractionSeconds: distractionStats.$3,
      quality: quality,
      qualityNote: quality != GazeQuality.normal ? '측정 불가/참고용' : null,
    );
  }

  static GazeQuality _assessQuality(int faceDetectedCount, int total) {
    if (total == 0) return GazeQuality.unavailable;
    final detectionRate = faceDetectedCount / total;
    if (detectionRate < 0.3) return GazeQuality.unavailable;
    if (detectionRate < 0.6) return GazeQuality.reference;
    return GazeQuality.normal;
  }

  // 분산 상태가 연속 1초 이상일 때만 1회로 카운트
  static (int count, double totalSeconds, double maxSeconds) _computeDistractionStats(
      List<GazeFrame> frames) {
    int count = 0;
    double totalSeconds = 0;
    double maxSeconds = 0;

    DateTime? distractionStart;

    for (int i = 0; i < frames.length; i++) {
      final frame = frames[i];
      if (!frame.isGazing && frame.faceDetected) {
        distractionStart ??= frame.timestamp;
      } else {
        if (distractionStart != null) {
          final durationMs =
              frame.timestamp.difference(distractionStart).inMilliseconds;
          if (durationMs >= _distractionThresholdMs) {
            count++;
            final seconds = durationMs / 1000;
            totalSeconds += seconds;
            if (seconds > maxSeconds) maxSeconds = seconds;
          }
          distractionStart = null;
        }
      }
    }

    if (distractionStart != null && frames.isNotEmpty) {
      final durationMs = frames.last.timestamp
          .difference(distractionStart)
          .inMilliseconds;
      if (durationMs >= _distractionThresholdMs) {
        count++;
        final seconds = durationMs / 1000;
        totalSeconds += seconds;
        if (seconds > maxSeconds) maxSeconds = seconds;
      }
    }

    return (count, totalSeconds, maxSeconds);
  }
}
