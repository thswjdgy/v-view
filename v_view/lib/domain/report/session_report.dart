import '../gaze/gaze_metrics.dart';
import '../interview/interview_question.dart';
import '../session_setup/session_input.dart';

class ImprovementPoint {
  final String title;
  final String description;
  final String evidenceMetric;

  const ImprovementPoint({
    required this.title,
    required this.description,
    required this.evidenceMetric,
  });
}

/// AI 피드백 응답 — 개선 포인트 TOP3 + 질문별 요약·평가(Q&A 순서, 답변 없으면 null)
class AiFeedback {
  final List<ImprovementPoint> improvements;
  final List<String?> summaries;
  final List<AnswerEvaluation?> evaluations;

  const AiFeedback({
    required this.improvements,
    this.summaries = const [],
    this.evaluations = const [],
  });
}

class SessionReport {
  final String id;
  final DateTime createdAt;
  final InterviewType interviewType;
  final GazeMetrics gazeMetrics;
  final List<QuestionAnswer> qaList;
  final int totalQuestions;
  final int totalDurationSeconds;
  final List<ImprovementPoint> improvementPoints;
  final bool isAiFeedbackAvailable;

  const SessionReport({
    required this.id,
    required this.createdAt,
    required this.interviewType,
    required this.gazeMetrics,
    required this.qaList,
    required this.totalQuestions,
    required this.totalDurationSeconds,
    required this.improvementPoints,
    this.isAiFeedbackAvailable = true,
  });
}
