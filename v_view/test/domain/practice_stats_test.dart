import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/domain/history/session_history.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/domain/stats/practice_stats.dart';

SessionHistoryItem _item(DateTime at, {double gaze = 80, int seconds = 300}) =>
    SessionHistoryItem(
      id: at.toIso8601String(),
      createdAt: at,
      interviewType: InterviewType.job,
      position: '백엔드',
      company: '카카오',
      gazeRate: gaze,
      distractionCount: 0,
      totalQuestions: 3,
      totalDurationSeconds: seconds,
    );

void main() {
  // 2026-11-18 (수요일) 15:00 기준
  final now = DateTime(2026, 11, 18, 15);

  group('PracticeStats.averageGazeRate / bestGazeRate / totalMinutes', () {
    test('기록 없으면 0', () {
      expect(PracticeStats.averageGazeRate([]), 0);
      expect(PracticeStats.bestGazeRate([]), 0);
      expect(PracticeStats.totalMinutes([]), 0);
    });

    test('평균·최고·누적 시간(올림) 계산', () {
      final items = [
        _item(now, gaze: 60, seconds: 90),
        _item(now, gaze: 90, seconds: 150),
      ];
      expect(PracticeStats.averageGazeRate(items), 75);
      expect(PracticeStats.bestGazeRate(items), 90);
      expect(PracticeStats.totalMinutes(items), 4); // 240초 → 4분
    });
  });

  group('PracticeStats.streakDays', () {
    test('오늘 포함 3일 연속', () {
      final items = [
        _item(now),
        _item(now.subtract(const Duration(days: 1))),
        _item(now.subtract(const Duration(days: 2))),
        _item(now.subtract(const Duration(days: 5))), // 끊김
      ];
      expect(PracticeStats.streakDays(items, now: now), 3);
    });

    test('오늘 기록이 없어도 어제까지의 연속은 유지', () {
      final items = [
        _item(now.subtract(const Duration(days: 1))),
        _item(now.subtract(const Duration(days: 2))),
      ];
      expect(PracticeStats.streakDays(items, now: now), 2);
    });

    test('이틀 전이 마지막이면 연속 0', () {
      final items = [_item(now.subtract(const Duration(days: 2)))];
      expect(PracticeStats.streakDays(items, now: now), 0);
    });

    test('같은 날 여러 번 연습해도 1일로 센다', () {
      final items = [_item(now), _item(now.subtract(const Duration(hours: 3)))];
      expect(PracticeStats.streakDays(items, now: now), 1);
    });
  });

  group('PracticeStats.sessionsThisWeek / weeklyProgress', () {
    test('월요일 00:00 이후 기록만 이번 주로 집계', () {
      final monday = DateTime(2026, 11, 16); // 2026-11-16 월
      final items = [
        _item(now), // 수
        _item(monday), // 월 00:00 포함
        _item(monday.subtract(const Duration(minutes: 1))), // 지난주 일요일 제외
      ];
      expect(PracticeStats.sessionsThisWeek(items, now: now), 2);
    });

    test('weeklyProgress 는 goal 대비 비율, 1.0 에서 상한', () {
      final items = [_item(now), _item(now), _item(now), _item(now)];
      expect(PracticeStats.weeklyProgress(items, goal: 3, now: now), 1.0);
      expect(PracticeStats.weeklyProgress(items, goal: 8, now: now), 0.5);
      expect(PracticeStats.weeklyProgress(items, goal: 0, now: now), 0);
    });
  });

  group('PracticeStats.gradeLabel', () {
    test('80 이상 우수함, 60 이상 보통, 그 외 분발', () {
      expect(PracticeStats.gradeLabel(80), '우수함');
      expect(PracticeStats.gradeLabel(79.9), '보통');
      expect(PracticeStats.gradeLabel(60), '보통');
      expect(PracticeStats.gradeLabel(59), '분발');
    });
  });
}
