import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../../domain/gaze/gaze_calculator.dart';
import '../../../domain/gaze/gaze_frame.dart';
import '../../../domain/gaze/gaze_metrics.dart';
import 'web_face_detector.dart';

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
  bool _isLookingAtCamera(Face face) => GazeCalculator.isFacingCamera(
        yaw: face.headEulerAngleY ?? 0,
        roll: face.headEulerAngleZ ?? 0,
      );

  final WebFaceDetector _web = WebFaceDetector();

  /// 웹: 카메라로 찍은 사진(blob URL) 1장을 분석한다.
  /// 얼굴 감지 라이브러리를 못 불러오면 예외 — 호출한 쪽에서 "측정 불가" 로 처리한다.
  Future<GazeFrame> analyzeWebImage(String imageUrl) async {
    final corners = await _web.detect(imageUrl);
    if (corners == null) {
      return GazeFrame(isGazing: false, faceDetected: false, timestamp: DateTime.now());
    }
    final pose = GazeCalculator.poseFromEyeCorners(corners);
    return GazeFrame(
      isGazing: GazeCalculator.isFacingCamera(yaw: pose.yaw, roll: pose.roll),
      faceDetected: true,
      timestamp: DateTime.now(),
    );
  }

  /// 시선 지표 계산은 domain 의 [GazeCalculator] 가 맡는다.
  GazeMetrics computeMetrics(List<GazeFrame> frames) =>
      GazeCalculator.computeMetrics(frames);

  Future<void> dispose() => _detector.close();
}
