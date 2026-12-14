import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../data/remote/gaze/camera_frame_converter.dart';
import '../../domain/interview/interview_question.dart';
import '../../services/speech_service.dart';
import '../../services/tts_service.dart';
import '../../state/gaze/gaze_provider.dart';
import '../../state/interview/interview_provider.dart';
import '../../state/session_setup/session_setup_provider.dart';
import '../../state/settings/settings_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/score_ring.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';
import '../common/error_display.dart';
import '../report/report_screen.dart';
import 'widgets/timer_widget.dart';
import '../../widgets/keep_all_text.dart';
import '../../widgets/tappable.dart';

/// 실시간 모의 면접 — designex/stitch_v_view_ai_interview_coach (3)/screen.png
/// 전면 카메라 위에 질문 카드 / 답변 패널 / 마이크 중심 컨트롤 바를 띄운다.
class InterviewScreen extends ConsumerStatefulWidget {
  const InterviewScreen({super.key});

  @override
  ConsumerState<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends ConsumerState<InterviewScreen>
    with WidgetsBindingObserver {
  Timer? _timer;

  /// 웹 시선 분석 주기 — 이미지 스트림이 없어 사진을 찍어 분석한다
  Timer? _webGazeTimer;
  static const _webGazeInterval = Duration(milliseconds: 500);
  final _answerController = TextEditingController();
  int get _defaultTimerSeconds =>
      ref.read(sessionInputProvider).timerMinutes * 60;

  CameraController? _cameraController;
  bool _cameraReady = false;
  bool _cameraError = false;
  /// 카메라 오류의 원인이 권한 거부인지 (배너에서 설정 이동 제공)
  bool _cameraDenied = false;
  bool _micDenied = false;
  bool _isSubmitting = false;

  /// 면접관 목소리로 질문 읽기 (마이 탭에서 끌 수 있음)
  final _tts = TtsService();
  String? _spokenQuestionId;

  SpeechService? _speechService;
  bool _sttReady = false;
  bool _sttActive = false;
  StreamSubscription<String>? _sttSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 면접(질문·타이머)은 바로 시작하고, 카메라·음성 인식은 옆에서 준비한다.
    // 카메라가 늦게 응답해도 면접이 멈춰 있지 않게.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startSession();
      _initSpeech();
      _initCamera();
    });
  }

  /// 카메라가 이 시간 안에 준비되지 않으면 시선 분석 없이 진행
  static const _cameraTimeout = Duration(seconds: 8);

  Future<void> _initCamera() async {
    try {
      final micStatus = await Permission.microphone.status;
      if (mounted && micStatus.isPermanentlyDenied) {
        setState(() => _micDenied = true);
      }
    } catch (_) {}

    // 시작 전 권한 확인에서 "시선 분석 없이 진행"을 고른 경우 — 다시 묻지 않고 카메라를 끈다
    if (!kIsWeb) {
      try {
        final camStatus = await Permission.camera.status;
        if (!camStatus.isGranted && !camStatus.isLimited) {
          if (mounted) {
            setState(() {
              _cameraError = true;
              _cameraDenied = true;
            });
          }
          return;
        }
      } catch (_) {}
    }

    try {
      final cameras = await availableCameras().timeout(_cameraTimeout);
      if (cameras.isEmpty) {
        if (mounted) setState(() => _cameraError = true);
        return;
      }
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      try {
        await controller.initialize().timeout(_cameraTimeout);
      } catch (_) {
        await controller.dispose();
        rethrow;
      }
      if (!mounted) return;
      setState(() {
        _cameraController = controller;
        _cameraReady = true;
      });
      _startImageStream();
    } catch (_) {
      final status = await Permission.camera.status;
      if (mounted) {
        setState(() {
          _cameraError = true;
          _cameraDenied = !status.isGranted;
        });
      }
    }
  }

  /// 스트리밍 중일 때만 중지 — 아니면 CameraException 이 비동기로 튄다.
  void _stopImageStream() {
    _webGazeTimer?.cancel();
    _webGazeTimer = null;
    final controller = _cameraController;
    if (controller == null || !controller.value.isStreamingImages) return;
    controller.stopImageStream().catchError((_) {});
  }

  void _startImageStream() {
    final controller = _cameraController;
    if (controller == null) return;
    if (kIsWeb) {
      // 웹은 이미지 스트림이 없어 0.5초마다 사진을 찍어 MediaPipe 로 분석한다 (분석이 밀리면 그 회차는 건너뜀)
      _webGazeTimer ??= Timer.periodic(_webGazeInterval, (_) {
        if (!controller.value.isInitialized) return;
        ref
            .read(gazeProvider.notifier)
            .processWebImage(() async => (await controller.takePicture()).path);
      });
      return;
    }
    if (controller.value.isStreamingImages) return;
    final camera = controller.description;
    controller.startImageStream((image) {
      final inputImage = CameraFrameConverter.convert(image: image, camera: camera);
      if (inputImage != null) {
        ref.read(gazeProvider.notifier).processFrame(inputImage);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _webGazeTimer?.cancel();
    _answerController.dispose();
    _cameraController?.dispose();
    _sttSub?.cancel();
    _speechService?.dispose();
    _tts.stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _initSpeech() async {
    final service = SpeechService();
    final ok = await service.initialize();
    if (!mounted) return;
    if (ok) {
      _sttSub = service.textStream.listen((text) {
        if (!mounted) return;
        _answerController.text = text;
        _answerController.selection =
            TextSelection.collapsed(offset: text.length);
      });
      setState(() {
        _speechService = service;
        _sttReady = true;
      });
    } else {
      await service.dispose();
    }
  }

  Future<void> _toggleMic() async {
    final service = _speechService;
    if (service == null) return;
    if (_sttActive) {
      await service.stopListening();
      if (mounted) setState(() => _sttActive = false);
    } else {
      await _tts.stop(); // 질문 읽는 소리가 답변으로 인식되지 않게
      _answerController.clear();
      await service.startListening();
      if (mounted) setState(() => _sttActive = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.paused) {
      _pauseSession();
      _stopImageStream();
    } else if (lifecycle == AppLifecycleState.resumed) {
      _startImageStream();
    }
  }

  void _startSession() {
    final input = ref.read(sessionInputProvider);
    ref.read(gazeProvider.notifier).start();
    if (ref.read(interviewProvider).questions.isEmpty) {
      ref.read(interviewProvider.notifier).start(input);
    }
    _startTimer();
    _speakCurrentQuestion();
  }

  /// 현재 질문을 읽는다. [force] 면 설정·중복과 상관없이 다시 읽는다 (다시 듣기 버튼).
  void _speakCurrentQuestion({bool force = false}) {
    if (!force && !ref.read(settingsProvider).questionVoiceEnabled) return;
    final s = ref.read(interviewProvider);
    final q = s.currentQuestion;
    if (q == null || s.phase != InterviewPhase.inProgress) return;
    if (!force && _spokenQuestionId == q.id) return;
    _spokenQuestionId = q.id;
    _tts.speak(q.text);
  }

  void _startTimer() {
    _timer?.cancel();
    ref.read(interviewProvider.notifier).resetTimer(_defaultTimerSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      final state = ref.read(interviewProvider);
      if (state.phase != InterviewPhase.inProgress) return;
      if (state.timerSeconds <= 0) {
        _timer?.cancel();
        await _submitAndNext(auto: true);
      } else {
        ref.read(interviewProvider.notifier).tickTimer();
      }
    });
  }

  void _pauseSession() {
    _timer?.cancel();
    _tts.stop();
    ref.read(interviewProvider.notifier).pause();
  }

  void _resumeSession() {
    ref.read(interviewProvider.notifier).resume();
    _startTimer();
  }

  Future<void> _submitAndNext({bool auto = false}) async {
    if (_isSubmitting) return;
    if (_sttActive) {
      await _speechService?.stopListening();
      if (mounted) setState(() => _sttActive = false);
    }
    setState(() => _isSubmitting = true);
    _tts.stop();
    final answer = _answerController.text.trim();
    _answerController.clear();
    _timer?.cancel();
    if (auto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('답변 시간이 끝나 다음 질문으로 넘어가요.')),
      );
    }
    await ref.read(interviewProvider.notifier).nextQuestion(answer);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ref.read(interviewProvider).phase == InterviewPhase.inProgress) {
      _startTimer();
    }
  }

  void _finishSession() {
    _timer?.cancel();
    _tts.stop();
    _stopImageStream();
    ref.read(gazeProvider.notifier).stop();
    ref.read(interviewProvider.notifier).finish();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(interviewProvider);

    ref.listen(interviewProvider, (_, next) {
      if (next.phase == InterviewPhase.finished) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ReportScreen()),
        );
      }
    });

    // 시선 이탈이 길어지면 진동으로 한 번 알린다 (마이 탭에서 끌 수 있음)
    final alertEnabled = ref.watch(settingsProvider.select((s) => s.gazeAlertEnabled));
    ref.listen(gazeProvider.select((g) => g.isLongDistracted), (prev, next) {
      if (next && prev != true && alertEnabled &&
          ref.read(interviewProvider).phase == InterviewPhase.inProgress) {
        HapticFeedback.mediumImpact();
      }
    });
    final inProgress = state.phase == InterviewPhase.inProgress;

    // 새 질문이 화면에 뜨면 읽어준다 (꼬리 질문 포함)
    ref.listen(
      interviewProvider.select((s) => (s.phase, s.currentQuestion?.id)),
      (_, next) {
        if (next.$1 == InterviewPhase.inProgress) _speakCurrentQuestion();
      },
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => _showExitDialog(),
      child: Scaffold(
        backgroundColor: AppColors.inverseSurface,
        body: Stack(
          children: [
            if (_cameraReady && _cameraController != null)
              Positioned.fill(child: _CoverCameraPreview(controller: _cameraController!))
            else
              const Positioned.fill(child: _CameraPlaceholder()),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.45),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.55),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
            // 얼굴이 안 잡히면 화면 가운데에 얼굴 위치 가이드
            if (_cameraReady && inProgress) const Positioned.fill(child: _FaceGuide()),
            SafeArea(child: _buildBody(state)),
            if (alertEnabled && inProgress) const Positioned.fill(child: _GazeAlert()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(InterviewState state) {
    return switch (state.phase) {
      InterviewPhase.loadingQuestions => const _LoadingPanel(),
      InterviewPhase.idle when state.errorMessage != null => _GlassPanel(
          margin: const EdgeInsets.all(24),
          child: ErrorDisplay(
            message: state.errorMessage!,
            onRetry: () {
              final input = ref.read(sessionInputProvider);
              ref.read(interviewProvider.notifier).start(input);
            },
            secondaryLabel: '기본 질문으로 연습하기',
            onSecondary: () {
              ref
                  .read(interviewProvider.notifier)
                  .startWithQuestionBank(ref.read(sessionInputProvider));
              _startTimer();
            },
          ),
        ),
      InterviewPhase.inProgress => _buildInterviewBody(state),
      InterviewPhase.paused => _buildPausedBody(),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _buildInterviewBody(InterviewState state) {
    final q = state.currentQuestion;
    if (q == null) return const SizedBox.shrink();
    final total = state.questions.length;
    final current = state.currentIndex + 1;

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      // ── 상단: 종료 / 진행바 / 시선 집중도 ──
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Row(
                          children: [
                            _GlassIconButton(
                              icon: Icons.close_rounded,
                              onTap: _showExitDialog,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _ProgressBar(current: state.currentIndex, total: total),
                            ),
                            const SizedBox(width: 12),
                            const _LiveGazePill(),
                          ],
                        ),
                      ),
                      if (_cameraError || _micDenied)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Column(
                            children: [
                              if (_cameraError)
                                _StatusBanner(
                                  icon: Icons.videocam_off_rounded,
                                  message: _cameraDenied
                                      ? '카메라 권한이 없어 시선 분석이 꺼졌어요'
                                      : '카메라를 사용할 수 없어 시선 분석이 꺼졌어요',
                                  onTap: _cameraDenied ? openAppSettings : null,
                                ),
                              if (_micDenied)
                                const _StatusBanner(
                                  icon: Icons.mic_off_rounded,
                                  message: '마이크 권한이 없어 음성 답변을 쓸 수 없어요',
                                  onTap: openAppSettings,
                                ),
                            ],
                          ),
                        ),
                      // ── 질문 카드 ──
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: _QuestionPanel(
                          question: q,
                          current: current,
                          total: total,
                          timerSeconds: state.timerSeconds,
                          onReplay: () => _speakCurrentQuestion(force: true),
                        ),
                      ),
                      const Spacer(),
                      // ── 답변 패널 ──
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: _AnswerPanel(
                          controller: _answerController,
                          listening: _sttActive,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // ── 하단 컨트롤 바 ──
        _GlassPanel(
          radius: 28,
          bottomRounded: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: VViewChip(
                      label: '$current / $total',
                      icon: Icons.format_list_numbered_rounded,
                    ),
                  ),
                ),
                _MicButton(
                  enabled: _sttReady && !_micDenied,
                  active: _sttActive,
                  onTap: _toggleMic,
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: VViewButton(
                      label: state.isLastQuestion ? '완료' : '다음 질문',
                      icon: Icon(state.isLastQuestion
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded),
                      variant: VViewButtonVariant.outline,
                      expanded: false,
                      height: 48,
                      fontSize: 14,
                      isLoading: _isSubmitting,
                      onPressed: _isSubmitting ? null : () => _submitAndNext(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPausedBody() {
    return Center(
      child: _GlassPanel(
        margin: const EdgeInsets.all(24),
        radius: 24,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pause_circle_outline_rounded,
                  color: AppColors.primary, size: 48),
              const SizedBox(height: 12),
              Text('면접이 일시정지되었습니다.', style: context.text.headlineSmall),
              const SizedBox(height: 6),
              Text(
                '앱을 벗어나면 타이머가 자동으로 멈춰요.',
                textAlign: TextAlign.center,
                style: context.text.bodySmall,
              ),
              const SizedBox(height: 24),
              VViewButton(
                label: '이어서 진행',
                leadingIcon: Icons.play_arrow_rounded,
                onPressed: _resumeSession,
              ),
              const SizedBox(height: 10),
              VViewButton(
                label: '종료하고 리포트 보기',
                variant: VViewButtonVariant.outline,
                onPressed: _finishSession,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('면접 종료'),
        content: const Text('지금까지의 답변으로 리포트를 생성합니다. 종료할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('계속하기'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              Navigator.pop(dialogCtx);
              _finishSession();
            },
            child: const Text('종료'),
          ),
        ],
      ),
    );
  }
}

// ── 카메라 없을 때 배경 ──────────────────────────────────────────────────────
class _CameraPlaceholder extends StatelessWidget {
  const _CameraPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.inverseSurface,
      alignment: Alignment.center,
      child: Opacity(
        opacity: 0.25,
        child: const VBotMascot(size: 160, mood: VBotMood.attentive),
      ),
    );
  }
}

// ── 얼굴 위치 가이드 (명세 2.1.2) ─────────────────────────────────────────
class _FaceGuide extends ConsumerWidget {
  const _FaceGuide();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final show = ref.watch(
        gazeProvider.select((g) => g.frames.isNotEmpty && !g.faceDetected));
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: show ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        child: Align(
          alignment: const Alignment(0, -0.1),
          // 안내 문구는 원 안에 둔다 — 원 아래에 두면 답변이 길어질 때 답변 칸에 가려진다
          child: Container(
            width: 190,
            height: 250,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              shape: OvalBorder(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.85), width: 3),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '얼굴이 원 안에\n들어오게 맞춰 주세요',
                textAlign: TextAlign.center,
                style: context.text.labelMedium?.copyWith(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── 시선 이탈 실시간 경고 (명세 2.2.2) ────────────────────────────────────
class _GazeAlert extends ConsumerWidget {
  const _GazeAlert();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final show = ref.watch(gazeProvider.select((g) => g.isLongDistracted));
    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0, 0.15),
        child: AnimatedScale(
          scale: show ? 1 : 0.8,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: show ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(100),
                boxShadow: const [
                  BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.visibility_rounded, size: 18, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    '화면을 바라봐 주세요',
                    style: context.text.titleSmall?.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── 질문 패널 ──────────────────────────────────────────────────────────────
class _QuestionPanel extends StatelessWidget {
  final InterviewQuestion question;
  final int current;
  final int total;
  final int timerSeconds;
  final VoidCallback onReplay;

  const _QuestionPanel({
    required this.question,
    required this.current,
    required this.total,
    required this.timerSeconds,
    required this.onReplay,
  });

  @override
  Widget build(BuildContext context) {
    final isFollowUp = question.isFollowUp;
    final intent = question.intent;
    final text = question.text;

    return _GlassPanel(
      radius: 20,
      child: Stack(
        children: [
          Positioned(
            right: 4,
            top: 4,
            child: Opacity(
              opacity: 0.10,
              child: const VBotMascot(size: 80, showBody: false, mood: VBotMood.attentive),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // 칩이 길면 잘리지 않고 다음 줄로 내려간다.
                    // "몇 번째 질문"은 위 진행 막대와 아래 1/N 표시에 있으니 여기선 생략
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (isFollowUp)
                            const VViewChip(label: '꼬리 질문', dense: true, selected: true),
                          VViewChip(
                            label: intent,
                            icon: Icons.record_voice_over_rounded,
                            dense: true,
                            color: AppColors.secondaryContainer.withValues(alpha: 0.14),
                            textColor: AppColors.secondary,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onReplay,
                      tooltip: '질문 다시 듣기',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.volume_up_rounded,
                          size: 20, color: AppColors.primary),
                    ),
                    TimerWidget(seconds: timerSeconds),
                  ],
                ),
                const SizedBox(height: 14),
                KeepAllText(text, style: context.text.headlineMedium),
                const SizedBox(height: 10),
                KeepAllText(
                  '구체적인 사례를 들어 답변해 보세요. V-Bot이 핵심 키워드를 분석 중입니다.',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── 답변 패널 ──────────────────────────────────────────────────────────────
class _AnswerPanel extends StatelessWidget {
  final TextEditingController controller;
  final bool listening;
  const _AnswerPanel({required this.controller, required this.listening});

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  listening ? Icons.graphic_eq_rounded : Icons.edit_note_rounded,
                  size: 16,
                  color: listening ? AppColors.secondary : AppColors.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Text(
                  listening ? '듣고 있어요... 말씀해 주세요' : '내 답변',
                  style: context.text.labelMedium?.copyWith(
                    color: listening ? AppColors.secondary : AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            TextField(
              controller: controller,
              style: context.text.bodyLarge,
              decoration: InputDecoration(
                hintText: '마이크로 말하거나 직접 입력하세요...',
                hintStyle: context.text.bodyLarge?.copyWith(color: AppColors.outline),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                isDense: true,
              ),
              minLines: 2,
              maxLines: 5,
              textInputAction: TextInputAction.newline,
            ),
          ],
        ),
      ),
    );
  }
}

// ── 마이크 버튼 (3D) ────────────────────────────────────────────────────────
class _MicButton extends StatefulWidget {
  final bool enabled;
  final bool active;
  final VoidCallback onTap;
  const _MicButton({required this.enabled, required this.active, required this.onTap});

  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton> with SingleTickerProviderStateMixin {
  // initState 에서 만든다 — 지연 생성(late)이면 한 번도 안 쓰인 채 dispose 될 때
  // 비활성 위젯에서 Ticker 를 만들다 오류가 난다.
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  }

  @override
  void didUpdateWidget(covariant _MicButton old) {
    super.didUpdateWidget(old);
    if (widget.active && !_pulse.isAnimating) _pulse.repeat();
    if (!widget.active && _pulse.isAnimating) _pulse.stop();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = !widget.enabled
        ? '음성 인식 불가'
        : widget.active
            ? '답변 중...'
            : '탭하여 말하기';
    final bg = !widget.enabled
        ? AppColors.surfaceContainerHigh
        : AppColors.primaryContainer;
    final iconColor = !widget.enabled
        ? AppColors.onSurfaceVariant
        : widget.active
            ? AppColors.secondaryContainer
            : AppColors.onPrimaryContainer;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 84,
          height: 84,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (widget.active)
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, _) {
                    final t = _pulse.value;
                    return Container(
                      width: 64 + 20 * t,
                      height: 64 + 20 * t,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondaryContainer.withValues(alpha: 0.35 * (1 - t)),
                      ),
                    );
                  },
                ),
              Tappable(
                label: widget.active ? '음성 답변 멈추기' : '음성으로 답변하기',
                onTap: widget.enabled ? widget.onTap : null,
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                    boxShadow: widget.enabled
                        ? const [
                            BoxShadow(
                              color: AppColors.primaryShadow,
                              offset: Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    !widget.enabled
                        ? Icons.mic_off_rounded
                        : widget.active
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,
                    size: 30,
                    color: iconColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        Text(
          label,
          style: context.text.labelSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: widget.active ? AppColors.secondary : AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// ── 실시간 시선 집중도 ─────────────────────────────────────────────────────
class _LiveGazePill extends ConsumerWidget {
  const _LiveGazePill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gaze = ref.watch(gazeProvider);
    final frames = gaze.frames;
    final hasFace = gaze.faceDetected;
    final rate = frames.isEmpty
        ? 0.0
        : frames.where((f) => f.isGazing).length / frames.length * 100;
    final color = !hasFace
        ? AppColors.outlineVariant
        : gaze.isCurrentlyGazing
            ? AppColors.primaryContainer
            : AppColors.secondaryContainer;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScoreRing(
            progress: rate / 100,
            size: 34,
            strokeWidth: 4,
            color: color,
            animate: false,
            child: Icon(
              hasFace ? Icons.visibility_rounded : Icons.face_retouching_off_rounded,
              size: 14,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('시선 집중도', style: context.text.labelSmall),
              Text(
                gaze.detectorUnavailable
                    ? '측정 불가' // 웹에서 얼굴 감지 도구를 못 불러온 경우
                    : !hasFace && frames.isEmpty
                        ? '측정 중'
                        : '${rate.toStringAsFixed(0)}%',
                style: context.text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: hasFace ? AppColors.primary : AppColors.onSurfaceVariant,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 공통 글래스 패널 / 버튼 ────────────────────────────────────────────────
class _GlassPanel extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool bottomRounded;
  final EdgeInsetsGeometry? margin;

  const _GlassPanel({
    required this.child,
    this.radius = 16,
    this.bottomRounded = true,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: bottomRounded
            ? BorderRadius.circular(radius)
            : BorderRadius.vertical(top: Radius.circular(radius)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _GlassIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tappable(
      label: '면접 종료',
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final int current;
  final int total;
  const _ProgressBar({required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : current / total;
    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        builder: (_, value, _) => LinearProgressIndicator(
          value: value,
          minHeight: 8,
          backgroundColor: Colors.white.withValues(alpha: 0.35),
          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryContainer),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final IconData icon;
  final String message;

  /// 있으면 배너 끝에 "설정 열기"를 보여주고 탭하면 실행한다 (권한 거부 안내용)
  final VoidCallback? onTap;
  const _StatusBanner({required this.icon, required this.message, this.onTap});

  @override
  Widget build(BuildContext context) {
    final banner = Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: KeepAllText(
              message,
              style: context.text.labelMedium?.copyWith(color: Colors.white),
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            Text(
              '설정 열기',
              style: context.text.labelMedium?.copyWith(
                color: Colors.white,
                decoration: TextDecoration.underline,
                decorationColor: Colors.white,
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 16, color: Colors.white),
          ],
        ],
      ),
    );
    if (onTap == null) return banner;
    return Tappable(label: '$message. 설정 열기', onTap: onTap, child: banner);
  }
}

/// 전면 카메라 프리뷰를 화면 비율에 맞춰 잘라서(cover) 채운다.
/// Positioned.fill 에 CameraPreview 를 바로 넣으면 얼굴이 늘어나 보인다.
class _CoverCameraPreview extends StatelessWidget {
  final CameraController controller;
  const _CoverCameraPreview({required this.controller});

  @override
  Widget build(BuildContext context) {
    final size = controller.value.previewSize;
    if (size == null) return CameraPreview(controller);
    // previewSize 는 가로(landscape) 기준이라 세로 화면에서는 가로세로를 뒤집는다.
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: _GlassPanel(
        margin: const EdgeInsets.all(24),
        radius: 24,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VBotMascot(size: 100, mood: VBotMood.thinking, animate: true),
              const SizedBox(height: 16),
              const CircularProgressIndicator(
                  color: AppColors.primaryContainer, strokeWidth: 3),
              const SizedBox(height: 16),
              Text(
                'V-Bot이 맞춤 질문을 준비 중이에요...',
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
