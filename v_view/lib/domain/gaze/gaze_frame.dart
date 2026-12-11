/// 카메라 프레임 1장의 시선 판정 결과 (ML Kit 분석 결과를 담는 순수 Dart 값)
class GazeFrame {
  final bool isGazing;
  final bool faceDetected;
  final DateTime timestamp;

  const GazeFrame({
    required this.isGazing,
    required this.faceDetected,
    required this.timestamp,
  });
}
