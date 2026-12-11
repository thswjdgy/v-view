import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../domain/report/session_report.dart';
import '../../domain/gaze/gaze_metrics.dart';
import '../../domain/interview/interview_question.dart';
import '../../domain/session_setup/session_input.dart';
import '../../domain/history/session_history.dart';
import '../../data/remote/ai/claude_api_service.dart';
import '../../data/local/report/report_local_datasource.dart';
import '../../data/local/history/history_local_datasource.dart';
import '../interview/interview_provider.dart';

enum ReportPhase { idle, generating, done, error }

class ReportState {
  final ReportPhase phase;
  final SessionReport? report;
  final String? errorMessage;

  const ReportState({
    this.phase = ReportPhase.idle,
    this.report,
    this.errorMessage,
  });

  ReportState copyWith({
    ReportPhase? phase,
    SessionReport? report,
    String? errorMessage,
  }) {
    return ReportState(
      phase: phase ?? this.phase,
      report: report,
      errorMessage: errorMessage,
    );
  }
}

final reportLocalDatasource = Provider((_) => ReportLocalDatasource());
final historyLocalDatasource = Provider((_) => HistoryLocalDatasource());

final reportProvider =
    StateNotifierProvider<ReportNotifier, ReportState>((ref) {
  return ReportNotifier(
    ref.read(claudeApiServiceProvider),
    ref.read(reportLocalDatasource),
    ref.read(historyLocalDatasource),
  );
});

class ReportNotifier extends StateNotifier<ReportState> {
  final ClaudeApiService _api;
  final ReportLocalDatasource _reportRepo;
  final HistoryLocalDatasource _historyRepo;
  static const _uuid = Uuid();

  ReportNotifier(this._api, this._reportRepo, this._historyRepo)
      : super(const ReportState());

  Future<void> generate({
    required InterviewType interviewType,
    required String position,
    required String company,
    required List<QuestionAnswer> qaList,
    required GazeMetrics gazeMetrics,
    required int totalDurationSeconds,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async {
    state = state.copyWith(phase: ReportPhase.generating);
    final id = _uuid.v4();

    List<ImprovementPoint> improvements;
    bool aiFeedbackAvailable = true;

    try {
      final feedback = await _api.generateFeedback(
        qaList: qaList,
        gazeMetrics: gazeMetrics,
        style: style,
      );
      improvements = feedback.improvements.isEmpty
          ? _fallbackImprovements(gazeMetrics)
          : feedback.improvements;
      qaList = withAiResults(qaList, feedback.summaries, feedback.evaluations);
    } on Exception {
      aiFeedbackAvailable = false;
      improvements = _fallbackImprovements(gazeMetrics);
    }

    final report = SessionReport(
      id: id,
      createdAt: DateTime.now(),
      interviewType: interviewType,
      gazeMetrics: gazeMetrics,
      qaList: qaList,
      totalQuestions: qaList.length,
      totalDurationSeconds: totalDurationSeconds,
      improvementPoints: improvements,
      isAiFeedbackAvailable: aiFeedbackAvailable,
    );

    _reportRepo.save(report);
    _historyRepo.save(SessionHistoryItem(
      id: id,
      createdAt: report.createdAt,
      interviewType: interviewType,
      position: position,
      company: company,
      gazeRate: gazeMetrics.gazeRate,
      distractionCount: gazeMetrics.distractionCount,
      totalDistractionSeconds: gazeMetrics.totalDistractionSeconds,
      gazeMeasured: gazeMetrics.quality != GazeQuality.unavailable,
      totalQuestions: qaList.length,
      totalDurationSeconds: totalDurationSeconds,
    ));

    state = state.copyWith(phase: ReportPhase.done, report: report);
  }

  SessionReport? loadById(String id) => _reportRepo.load(id);

  /// Q&A 에 AI 요약·평가를 순서대로 붙인다. 답변이 비어 있으면 붙이지 않는다.
  static List<QuestionAnswer> withAiResults(
    List<QuestionAnswer> qaList,
    List<String?> summaries, [
    List<AnswerEvaluation?> evaluations = const [],
  ]) {
    return [
      for (var i = 0; i < qaList.length; i++)
        () {
          final empty = qaList[i].userAnswer.trim().isEmpty;
          return QuestionAnswer(
            question: qaList[i].question,
            userAnswer: qaList[i].userAnswer,
            answerDurationSeconds: qaList[i].answerDurationSeconds,
            aiSummary: empty || i >= summaries.length ? null : summaries[i],
            evaluation: empty || i >= evaluations.length ? null : evaluations[i],
          );
        }(),
    ];
  }

  // AI 실패 시 시선 지표만으로 최소 피드백 제공
  List<ImprovementPoint> _fallbackImprovements(GazeMetrics gaze) {
    final points = <ImprovementPoint>[];

    // 시선을 측정하지 못했으면 0% 를 근거로 지적하지 않고 측정 환경을 안내한다
    if (gaze.quality == GazeQuality.unavailable) {
      return const [
        ImprovementPoint(
          title: '시선 측정 환경 점검',
          description: '얼굴이 잘 잡히지 않아 이번에는 시선을 측정하지 못했어요. 밝은 곳에서 카메라를 눈높이 정면에 두고 다시 연습해 보세요.',
          evidenceMetric: '얼굴 감지율 낮음',
        ),
        ImprovementPoint(
          title: '답변 구체성 향상',
          description: 'STAR 기법(상황→과제→행동→결과)으로 답변을 더 구체적으로 전달하는 연습을 권장합니다.',
          evidenceMetric: '답변 내용',
        ),
      ];
    }

    if (gaze.gazeRate < 70) {
      points.add(ImprovementPoint(
        title: '화면 응시 유지',
        description:
            '면접 중 카메라를 더 자주 바라보는 연습이 필요합니다. 현재 응시율 ${gaze.gazeRate.toStringAsFixed(0)}%.',
        evidenceMetric: '화면 응시율 ${gaze.gazeRate.toStringAsFixed(0)}%',
      ));
    }

    if (gaze.distractionCount >= 3) {
      points.add(ImprovementPoint(
        title: '시선 분산 줄이기',
        description:
            '면접 중 ${gaze.distractionCount}회 시선이 분산되었습니다. 시선을 안정적으로 유지하는 연습을 권장합니다.',
        evidenceMetric: '시선 분산 ${gaze.distractionCount}회',
      ));
    }

    if (gaze.maxDistractionSeconds >= 3.0) {
      points.add(ImprovementPoint(
        title: '장시간 시선 분산 개선',
        description:
            '최대 ${gaze.maxDistractionSeconds.toStringAsFixed(1)}초간 시선이 분산된 구간이 있습니다. 집중력 훈련을 권장합니다.',
        evidenceMetric: '최장 분산 ${gaze.maxDistractionSeconds.toStringAsFixed(1)}초',
      ));
    }

    if (points.isEmpty) {
      points.add(const ImprovementPoint(
        title: '답변 구체성 향상',
        description: '시선 지표는 양호합니다. STAR 기법으로 답변을 더 구체적으로 전달하는 연습을 권장합니다.',
        evidenceMetric: '화면 응시율',
      ));
    }

    return points.take(3).toList();
  }
}
