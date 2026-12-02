import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../../domain/gaze/gaze_calculator.dart';
import '../../../domain/gaze/gaze_frame.dart';
import '../../../domain/gaze/gaze_metrics.dart';

export '../../../domain/gaze/gaze_frame.dart';

class GazeAnalyzer {
  final FaceDetector _detector = FaceDetector(
    options: FaceDetectorOptions(
      enableClassification: false,
      enableLandmarks: false,
      enableTracking: false,
      performanceMode: FaceDetectorMode.fast,
    ),
  );

  Future<GazeFrame> analyze(InputImage image) async {
    try {
      final faces = await _detector.processImage(image);
      if (faces.isEmpty) {
        return GazeFrame(
          isGazing: false,
          faceDetected: false,
          timestamp: DateTime.now(),
        );
      }
      final face = faces.first;
      return GazeFrame(
        isGazing: _isLookingAtCamera(face),
        faceDetected: true,
        timestamp: DateTime.now(),
      );
    } catch (_) {
      return GazeFrame(
        isGazing: false,
        faceDetected: false,
        timestamp: DateTime.now(),
      );
    }
  }

  // 시선이 카메라 중앙을 향하는지 판단 (Euler Y, Z 각도 기준)
  bool _isLookingAtCamera(Face face) {
    final headEulerY = face.headEulerAngleY ?? 0;
    final headEulerZ = face.headEulerAngleZ ?? 0;
    return headEulerY.abs() < 15 && headEulerZ.abs() < 15;
  }

  /// 시선 지표 계산은 domain 의 [GazeCalculator] 가 맡는다.
  GazeMetrics computeMetrics(List<GazeFrame> frames) =>
      GazeCalculator.computeMetrics(frames);

  Future<void> dispose() => _detector.close();
}
