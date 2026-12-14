import 'dart:math' as math;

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

  /// 고개를 좌우로 돌리거나(yaw) 옆으로 기울인(roll) 각이 이 값(도) 안이면 화면을 보는 것으로 본다.
  static const facingLimitDegrees = 15.0;

  static bool isFacingCamera({required double yaw, required double roll}) =>
      yaw.abs() < facingLimitDegrees && roll.abs() < facingLimitDegrees;

  /// 두 눈 바깥 꼬리의 3차원 좌표 [x1, y1, z1, x2, y2, z2] 로 얼굴 방향(도)을 구한다 (웹 MediaPipe 용).
  /// 정면이면 두 점이 같은 깊이(z)에 수평으로 놓이고, 고개를 돌리면 한쪽이 앞으로 나오고(yaw),
  /// 기울이면 높이(y)가 달라진다(roll). 좌우 반전된 이미지여도 크기는 같다.
  static ({double yaw, double roll}) poseFromEyeCorners(List<double> p) {
    final dx = (p[3] - p[0]).abs();
    final dy = p[4] - p[1];
    final dz = p[5] - p[2];
    const toDeg = 180 / math.pi;
    return (
      yaw: math.atan2(dz, math.sqrt(dx * dx + dy * dy)) * toDeg,
      roll: math.atan2(dy, dx) * toDeg,
    );
  }
}
