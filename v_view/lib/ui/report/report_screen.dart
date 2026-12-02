import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/interview/interview_question.dart';
import '../../domain/report/session_report.dart';
import '../../state/gaze/gaze_provider.dart';
import '../../state/history/history_provider.dart';
import '../../state/interview/interview_provider.dart';
import '../../state/report/report_provider.dart';
import '../../state/session_setup/session_setup_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../session_setup/session_setup_screen.dart';
import 'widgets/report_view.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  /// 이 화면에서 리포트 생성을 시작했는지.
  /// reportProvider 는 전역이라 지난 리포트가 남아 있으므로, 시작 전에는
  /// 무조건 "정리 중" 화면을 보여 이전 결과가 한 프레임도 보이지 않게 한다 (VV-01 유형).
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _requested = true);
      _generateReport();
    });
  }

  Future<void> _generateReport() async {
    final interviewState = ref.read(interviewProvider);
    final gazeState = ref.read(gazeProvider);
    final sessionInput = ref.read(sessionInputProvider);
    final gazeMetrics = gazeState.latestMetrics ??
        ref.read(gazeProvider.notifier).computeFinalMetrics();

    final qaList = interviewState.questions.map((q) {
      return QuestionAnswer(
        question: q,
        userAnswer: interviewState.userAnswers[q.id] ?? '',
        answerDurationSeconds: interviewState.answerDurations[q.id] ?? 0,
      );
    }).toList();

    await ref.read(reportProvider.notifier).generate(
          interviewType: sessionInput.type,
          position: sessionInput.position,
          company: sessionInput.company,
          qaList: qaList,
          gazeMetrics: gazeMetrics,
          totalDurationSeconds: interviewState.elapsedSeconds,
          style: sessionInput.style,
        );

    // generate()가 기록을 Hive에 저장하므로 히스토리 목록을 새로고침
    if (mounted) ref.read(historyProvider.notifier).load();
  }

  Future<void> _copyToClipboard(SessionReport report) async {
    await Clipboard.setData(ClipboardData(text: buildReportShareText(report)));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('리포트가 클립보드에 복사됐습니다.')),
      );
    }
  }

  void _goHome() => Navigator.of(context).popUntil((r) => r.isFirst);

  void _practiceAgain() {
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    nav.push(MaterialPageRoute(builder: (_) => const SessionSetupScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final watched = ref.watch(reportProvider);
    final state = _requested ? watched : const ReportState(phase: ReportPhase.generating);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: '홈으로',
            onPressed: _goHome,
          ),
          title: const Text('면접 리포트'),
          actions: [
            if (state.phase == ReportPhase.done && state.report != null)
              IconButton(
                icon: const Icon(Icons.copy_rounded),
                tooltip: '리포트 복사',
                onPressed: () => _copyToClipboard(state.report!),
              ),
          ],
        ),
        body: switch (state.phase) {
          ReportPhase.generating || ReportPhase.idle => const _GeneratingView(),
          ReportPhase.done when state.report != null =>
            _buildReport(state.report!),
          ReportPhase.error => _ErrorView(onRetry: _generateReport),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }

  Widget _buildReport(SessionReport report) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: ReportView(
              report: report,
              history: ref.watch(historyProvider),
              bottom: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.bookmark_added_rounded,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '이 리포트는 기록 탭에 자동 저장되었어요.',
                      style: context.text.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              VViewButton(
                label: '다시 연습하기',
                leadingIcon: Icons.replay_rounded,
                onPressed: _practiceAgain,
              ),
              const SizedBox(height: 10),
              VViewButton(
                label: '홈으로 돌아가기',
                leadingIcon: Icons.home_rounded,
                variant: VViewButtonVariant.outline,
                onPressed: _goHome,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Generating view ────────────────────────────────────────────────────────

class _GeneratingView extends StatelessWidget {
  const _GeneratingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const VBotMascot(size: 120, mood: VBotMood.thinking, animate: true),
          const SizedBox(height: 24),
          const CircularProgressIndicator(
              color: AppColors.primaryContainer, strokeWidth: 3),
          const SizedBox(height: 20),
          Text('V-Bot이 피드백을 정리하고 있어요...', style: context.text.titleLarge),
          const SizedBox(height: 6),
          Text('답변과 시선 지표를 함께 분석 중입니다', style: context.text.bodySmall),
        ],
      ),
    );
  }
}

// ── Error view ─────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 56, color: AppColors.error),
            const SizedBox(height: 16),
            Text('리포트 생성에 실패했습니다.', style: context.text.titleLarge),
            const SizedBox(height: 6),
            Text(
              '네트워크 상태를 확인한 뒤 다시 시도해 주세요.',
              textAlign: TextAlign.center,
              style: context.text.bodySmall,
            ),
            const SizedBox(height: 20),
            VViewButton(label: '다시 시도', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
