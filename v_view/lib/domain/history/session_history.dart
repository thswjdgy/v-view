import '../session_setup/session_input.dart';

class SessionHistoryItem {
  final String id;
  final DateTime createdAt;
  final InterviewType interviewType;
  final String position;
  final String company;
  final double gazeRate;
  final int distractionCount;

  /// 시선 분산 총 시간(초). 이 필드가 생기기 전 기록은 0.
  final double totalDistractionSeconds;
  final int totalQuestions;
  final int totalDurationSeconds;

  const SessionHistoryItem({
    required this.id,
    required this.createdAt,
    required this.interviewType,
    required this.position,
    required this.company,
    required this.gazeRate,
    required this.distractionCount,
    this.totalDistractionSeconds = 0,
    required this.totalQuestions,
    required this.totalDurationSeconds,
  });
}
