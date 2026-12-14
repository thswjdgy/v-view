import '../history/session_history.dart';
import '../report/report_scores.dart';
import '../report/session_report.dart';

/// 홈/기록/마이 화면에서 공용으로 쓰는 연습 통계 계산 (순수 함수, 테스트 가능).
abstract final class PracticeStats {
  /// 여러 리포트에서 자주 나온 개선 포인트 (제목 기준, 많이 나온 순, 같으면 최근 것 우선).
  /// 기록 탭의 "자주 나온 개선 포인트" 태그에 쓴다 (InterviewAI 앱의 취약 영역 태그).
  static List<(String, int)> frequentImprovements(List<SessionReport> reports,
      {int limit = 5}) {
    final counts = <String, int>{};
    final lastSeen = <String, DateTime>{};
    for (final r in reports) {
      for (final p in r.improvementPoints) {
        final t = p.title.trim();
        if (t.isEmpty) continue;
        counts[t] = (counts[t] ?? 0) + 1;
        final prev = lastSeen[t];
        if (prev == null || r.createdAt.isAfter(prev)) lastSeen[t] = r.createdAt;
      }
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final c = counts[b]!.compareTo(counts[a]!);
        return c != 0 ? c : lastSeen[b]!.compareTo(lastSeen[a]!);
      });
    return [for (final k in keys.take(limit)) (k, counts[k]!)];
  }

  /// 최근 [recent]개 리포트 총점(ReportScores.total) 평균. 리포트가 없으면 0.
  /// 홈 "최근 평균 점수" — 리포트 화면의 총점과 같은 기준이다.
  static double averageTotalScore(List<SessionReport> reports, {int recent = 5}) {
    if (reports.isEmpty) return 0;
    final sorted = [...reports]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final picked = sorted.take(recent).toList();
    final sum = picked.fold<double>(0, (acc, r) => acc + ReportScores.from(r).total);
    return sum / picked.length;
  }

  /// 시선을 측정한 세션의 평균 응시율 (0~100). 측정한 기록이 없으면 0.
  static double averageGazeRate(List<SessionHistoryItem> items) {
    final measured = items.where((e) => e.gazeMeasured).toList();
    if (measured.isEmpty) return 0;
    final sum = measured.fold<double>(0, (acc, e) => acc + e.gazeRate);
    return sum / measured.length;
  }

  /// 시선을 측정한 세션 중 최고 응시율. 없으면 0.
  static double bestGazeRate(List<SessionHistoryItem> items) {
    final measured = items.where((e) => e.gazeMeasured);
    if (measured.isEmpty) return 0;
    return measured.map((e) => e.gazeRate).reduce((a, b) => a > b ? a : b);
  }

  /// 누적 연습 시간(분, 올림).
  static int totalMinutes(List<SessionHistoryItem> items) {
    final seconds = items.fold<int>(0, (acc, e) => acc + e.totalDurationSeconds);
    return (seconds / 60).ceil();
  }

  /// 오늘부터 거슬러 올라가며 하루도 빠짐없이 연습한 날 수.
  /// 오늘 기록이 없으면 어제부터 세어 "어제까지의 연속"을 유지한다.
  static int streakDays(List<SessionHistoryItem> items, {DateTime? now}) {
    if (items.isEmpty) return 0;
    final today = _dateOnly(now ?? DateTime.now());
    final days = items.map((e) => _dateOnly(e.createdAt)).toSet();

    var cursor = today;
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(cursor)) return 0;
    }

    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// 이번 주(월요일 시작) 완료한 세션 수.
  static int sessionsThisWeek(List<SessionHistoryItem> items, {DateTime? now}) {
    final today = _dateOnly(now ?? DateTime.now());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return items.where((e) => !_dateOnly(e.createdAt).isBefore(monday)).length;
  }

  /// 주간 목표 진행도 (0.0~1.0).
  static double weeklyProgress(
    List<SessionHistoryItem> items, {
    required int goal,
    DateTime? now,
  }) {
    if (goal <= 0) return 0;
    return (sessionsThisWeek(items, now: now) / goal).clamp(0.0, 1.0);
  }

  /// 응시율 등급 라벨 — 홈/기록 카드에 공통 표기.
  static String gradeLabel(double gazeRate) {
    if (gazeRate >= 80) return '우수함';
    if (gazeRate >= 60) return '보통';
    return '분발';
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
