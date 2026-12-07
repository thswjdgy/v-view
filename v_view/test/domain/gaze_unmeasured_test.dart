import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/data/local/history/history_local_datasource.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';
import 'package:v_view/domain/history/session_history.dart';
import 'package:v_view/domain/interview/interview_question.dart';
import 'package:v_view/domain/report/report_scores.dart';
import 'package:v_view/domain/report/session_report.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/domain/stats/practice_stats.dart';

/// 카메라가 없거나 얼굴이 거의 안 잡혀 시선을 측정하지 못한 연습 처리
SessionReport _report(GazeQuality quality) => SessionReport(
      id: 'r',
      createdAt: DateTime(2026, 12, 7),
      interviewType: InterviewType.job,
      gazeMetrics: GazeMetrics(
        gazeRate: 0,
        distractionCount: 0,
        totalDistractionSeconds: 0,
        maxDistractionSeconds: 0,
        quality: quality,
      ),
      qaList: const [
        QuestionAnswer(
          question: InterviewQuestion(id: 'q', text: '질문', intent: '의도'),
          userAnswer: '답변',
          evaluation: AnswerEvaluation(score: 80),
          answerDurationSeconds: 10,
        ),
      ],
      totalQuestions: 1,
      totalDurationSeconds: 60,
      improvementPoints: const [],
    );

SessionHistoryItem _item(double gaze, {bool measured = true}) => SessionHistoryItem(
      id: '$gaze-$measured',
      createdAt: DateTime(2026, 12, 7),
      interviewType: InterviewType.job,
      position: 'p',
      company: 'c',
      gazeRate: gaze,
      distractionCount: 0,
      gazeMeasured: measured,
      totalQuestions: 1,
      totalDurationSeconds: 60,
    );

void main() {
  test('측정 불가면 시선을 빼고 답변 2 : 표현력 1 로 총점을 낸다 (0점 처리하지 않음)', () {
    final s = ReportScores.from(_report(GazeQuality.unavailable));
    expect(s.gazeMeasured, isFalse);
    // 답변 80, 표현력 20(최소) → (80×0.4 + 20×0.2) / 0.6 = 60
    expect(s.total, closeTo(60, 0.001));

    // 측정했다면 시선 0% 가 그대로 반영된다
    final measured = ReportScores.from(_report(GazeQuality.reference));
    expect(measured.total, closeTo(80 * 0.4 + 20 * 0.2, 0.001));
  });

  test('응시율 평균·최고는 측정한 연습만으로 계산한다', () {
    final items = [_item(80), _item(60), _item(0, measured: false)];
    expect(PracticeStats.averageGazeRate(items), 70);
    expect(PracticeStats.bestGazeRate(items), 80);
    expect(PracticeStats.averageGazeRate([_item(0, measured: false)]), 0);
  });

  group('기록 저장', () {
    setUpAll(() async => Hive.openBox<Map>('history', bytes: Uint8List(0)));

    test('측정 여부가 저장되고, 필드가 없던 예전 기록은 측정한 것으로 읽힌다', () async {
      final ds = HistoryLocalDatasource()..save(_item(0, measured: false));
      expect(ds.loadAll().single.gazeMeasured, isFalse);
      await Hive.box<Map>('history').clear();
      Hive.box<Map>('history').put('old', {
        'id': 'old',
        'createdAt': DateTime(2026, 5, 1).toIso8601String(),
        'interviewType': 0,
        'position': 'p',
        'company': 'c',
        'gazeRate': 70.0,
        'distractionCount': 1,
        'totalQuestions': 3,
        'totalDurationSeconds': 200,
      });
      expect(ds.loadAll().single.gazeMeasured, isTrue);
    });
  });

  test('홈 "최근 평균 점수"는 리포트 총점과 같은 기준의 평균', () {
    final unmeasured = _report(GazeQuality.unavailable); // 총점 60
    expect(PracticeStats.averageTotalScore([unmeasured]), closeTo(60, 0.001));
    expect(PracticeStats.averageTotalScore([]), 0);
  });

  test('면접 유형 이름은 한 곳에서 정한다', () {
    expect(InterviewType.values.map((t) => t.label), ['직무 면접', '인성 면접', '대학 입시']);
    expect(InterviewType.job.shortLabel, '직무');
  });
}
