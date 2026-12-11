import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';
import 'package:v_view/domain/interview/interview_question.dart';
import 'package:v_view/domain/report/report_scores.dart';
import 'package:v_view/domain/report/session_report.dart';
import 'package:v_view/domain/session_setup/session_input.dart';

SessionReport _report({
  required double gazeRate,
  required List<String> answers,
  List<ImprovementPoint> points = const [],
}) =>
    SessionReport(
      id: 'r1',
      createdAt: DateTime(2026, 11, 18),
      interviewType: InterviewType.job,
      gazeMetrics: GazeMetrics(
        gazeRate: gazeRate,
        distractionCount: 0,
        totalDistractionSeconds: 0,
        maxDistractionSeconds: 0,
      ),
      qaList: answers
          .asMap()
          .entries
          .map((e) => QuestionAnswer(
                question: InterviewQuestion(
                    id: 'q${e.key}', text: 'Q${e.key}', intent: 'i'),
                userAnswer: e.value,
                answerDurationSeconds: 10,
              ))
          .toList(),
      totalQuestions: answers.length,
      totalDurationSeconds: 60,
      improvementPoints: points,
    );

void main() {
  group('ReportScores.from', () {
    test('답변 안정감 = 답변한 질문 비율', () {
      final s = ReportScores.from(_report(gazeRate: 90, answers: ['a b c', '', 'd']));
      expect(s.answer, closeTo(66.67, 0.01));
    });

    test('표현력은 공백을 뺀 평균 글자 수 기준 (200자 = 100), 최소 20 / 최대 98', () {
      final short = ReportScores.from(_report(gazeRate: 90, answers: ['한 단어']));
      expect(short.expression, 20);

      final long = ReportScores.from(
          _report(gazeRate: 90, answers: [List.filled(200, 'w').join(' ')]));
      expect(long.expression, 98);

      // 한국어 100자(공백 제외) 답변 → 50점
      final korean = '${'가' * 50} ${'나' * 50}';
      expect(ReportScores.from(_report(gazeRate: 90, answers: [korean])).expression, 50);
    });

    test('답변이 하나도 없으면 답변/표현력 0', () {
      final s = ReportScores.from(_report(gazeRate: 50, answers: ['', '']));
      expect(s.answer, 0);
      expect(s.expression, 0);
      expect(s.total, 20); // 50 * 0.4
    });

    test('총점 = 0.4*시선 + 0.4*답변 + 0.2*표현력', () {
      final words = List.filled(200, 'w').join(' '); // 200자 → 표현력 100 → 98 클램프
      final s = ReportScores.from(_report(gazeRate: 100, answers: [words]));
      expect(s.total, closeTo(100 * 0.4 + 100 * 0.4 + 98 * 0.2, 0.001));
      expect(s.totalRounded, 100);
      expect(s.emoji, '🎉');
    });

    test('개선 텍스트는 AI 개선 포인트가 있으면 첫 항목을 사용', () {
      final r = _report(
        gazeRate: 90,
        answers: ['답변'],
        points: const [
          ImprovementPoint(title: '구조화', description: 'STAR 기법', evidenceMetric: 'x'),
        ],
      );
      expect(ReportScores.from(r).improvementText(r), '구조화: STAR 기법');
    });

    test('개선 포인트가 없고 시선 60 미만이면 시선 관련 조언', () {
      final r = _report(gazeRate: 40, answers: ['답변']);
      expect(ReportScores.from(r).improvementText(r), contains('카메라'));
    });
  });
}
