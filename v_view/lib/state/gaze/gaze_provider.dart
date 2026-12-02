import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../data/remote/gaze/gaze_analyzer.dart';
import '../../domain/gaze/gaze_metrics.dart';

class GazeState {
  final bool isRunning;
  final List<GazeFrame> frames;
  final GazeMetrics? latestMetrics;
  final bool isCurrentlyGazing;
  final bool faceDetected;

  /// 얼굴은 보이는데 화면을 보지 않기 시작한 시각 (응시 중이거나 얼굴이 없으면 null)
  final DateTime? distractedSince;

  /// 시선 이탈이 [GazeNotifier.alertAfter] 이상 이어지는 중 — 실시간 경고 표시용
  final bool isLongDistracted;

  const GazeState({
    this.isRunning = false,
    this.frames = const [],
    this.latestMetrics,
    this.isCurrentlyGazing = true,
    this.faceDetected = false,
    this.distractedSince,
    this.isLongDistracted = false,
  });

  GazeState copyWith({
    bool? isRunning,
    List<GazeFrame>? frames,
    GazeMetrics? latestMetrics,
    bool? isCurrentlyGazing,
    bool? faceDetected,
    DateTime? Function()? distractedSince,
    bool? isLongDistracted,
  }) {
    return GazeState(
      isRunning: isRunning ?? this.isRunning,
      frames: frames ?? this.frames,
      latestMetrics: latestMetrics,
      isCurrentlyGazing: isCurrentlyGazing ?? this.isCurrentlyGazing,
      faceDetected: faceDetected ?? this.faceDetected,
      distractedSince:
          distractedSince != null ? distractedSince() : this.distractedSince,
      isLongDistracted: isLongDistracted ?? this.isLongDistracted,
    );
  }
}

final gazeAnalyzerProvider = Provider((_) => GazeAnalyzer());

final gazeProvider =
    StateNotifierProvider<GazeNotifier, GazeState>((ref) {
  return GazeNotifier(ref.read(gazeAnalyzerProvider));
});

class GazeNotifier extends StateNotifier<GazeState> {
  final GazeAnalyzer _analyzer;

  GazeNotifier(this._analyzer) : super(const GazeState());

  bool _processing = false;

  /// 이 시간 이상 화면을 보지 않으면 실시간 경고 (명세 2.2.2)
  static const alertAfter = Duration(seconds: 3);

  void start() => state = state.copyWith(
        isRunning: true,
        frames: [],
        distractedSince: () => null,
        isLongDistracted: false,
      );

  void stop() {
    final metrics = _analyzer.computeMetrics(state.frames);
    state = state.copyWith(
      isRunning: false,
      latestMetrics: metrics,
      distractedSince: () => null,
      isLongDistracted: false,
    );
  }

  /// 분석된 프레임 1개를 반영한다 (processFrame 이 호출, 테스트에서 직접 사용).
  void addFrame(GazeFrame frame) {
    if (!state.isRunning) return;
    final distracted = frame.faceDetected && !frame.isGazing;
    final since = distracted ? (state.distractedSince ?? frame.timestamp) : null;
    state = state.copyWith(
      frames: [...state.frames, frame],
      isCurrentlyGazing: frame.isGazing,
      faceDetected: frame.faceDetected,
      distractedSince: () => since,
      isLongDistracted:
          since != null && frame.timestamp.difference(since) >= alertAfter,
    );
  }

  Future<void> processFrame(InputImage inputImage) async {
    if (!state.isRunning || _processing) return;
    _processing = true;
    try {
      addFrame(await _analyzer.analyze(inputImage));
    } finally {
      _processing = false;
    }
  }

  void reset() => state = const GazeState();

  GazeMetrics computeFinalMetrics() =>
      _analyzer.computeMetrics(state.frames);
}
