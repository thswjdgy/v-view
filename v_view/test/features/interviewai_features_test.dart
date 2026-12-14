import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/data/local/report/report_local_datasource.dart';
import 'package:v_view/data/local/session/session_input_local_datasource.dart';
import 'package:v_view/data/remote/ai/claude_api_service.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';
import 'package:v_view/domain/interview/interview_question.dart';
import 'package:v_view/domain/interview/question_bank.dart';
import 'package:v_view/domain/report/report_scores.dart';
import 'package:v_view/domain/report/session_report.dart';
import 'package:v_view/domain/session_setup/job_catalog.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/domain/stats/practice_stats.dart';
import 'package:v_view/state/interview/interview_provider.dart';
import 'package:v_view/state/report/report_provider.dart';

/// 꼬리 질문 요청에 어떤 면접관 스타일이 전달됐는지 기록하는 가짜 API
class _RecordingApi extends Fake implements ClaudeApiService {
  InterviewerStyle? lastFollowUpStyle;

  @override
  Future<List<InterviewQuestion>> generateQuestions(SessionInput input) async =>
      throw Exception('offline');

  @override
  Future<InterviewQuestion?> generateFollowUp({
    required InterviewQuestion question,
    required String userAnswer,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async {
    lastFollowUpStyle = style;
    return null;
  }
}

const _input = SessionInput(
  type: InterviewType.university,
  position: '컴퓨터공학과',
  company: '한국대',
  selfIntroduction: '자소서',
  questionCount: 5,
  style: InterviewerStyle.pressure,
);

SessionReport _report(DateTime at, List<String> titles,
        {List<QuestionAnswer> qa = const []}) =>
    SessionReport(
      id: at.toIso8601String(),
      createdAt: at,
      interviewType: InterviewType.job,
      gazeMetrics: const GazeMetrics(
        gazeRate: 80,
        distractionCount: 1,
        totalDistractionSeconds: 1,
        maxDistractionSeconds: 1,
      ),
      qaList: qa,
      totalQuestions: qa.length,
      totalDurationSeconds: 60,
      improvementPoints: [
        for (final t in titles) ImprovementPoint(title: t, description: '', evidenceMetric: ''),
      ],
    );

void main() {
  group('기본 질문 은행', () {
    test('유형에 맞는 질문을 겹치지 않게 고른다', () {
      final qs = QuestionBank.pick(InterviewType.university, 5, random: Random(1));
      expect(qs.length, 5);
      expect(qs.map((q) => q.text).toSet().length, 5);
      expect(qs.every((q) => q.intent.isNotEmpty && !q.isFollowUp), isTrue);
    });

    test('요청 수가 은행보다 많으면 있는 만큼만', () {
      final size = QuestionBank.sizeOf(InterviewType.personality);
      expect(QuestionBank.pick(InterviewType.personality, 99).length, size);
    });
  });

  group('직무·전공 자동완성', () {
    test('앞부분이 맞는 항목이 먼저, 최대 6개', () {
      final s = JobCatalog.suggest('데이터', university: false);
      expect(s.first, startsWith('데이터'));
      expect(s.length, lessThanOrEqualTo(6));
    });

    test('중간 일치도 찾고, 대학입시는 전공 목록에서 찾는다', () {
      expect(JobCatalog.suggest('개발자', university: false), contains('백엔드 개발자'));
      expect(JobCatalog.suggest('컴퓨터', university: true), contains('컴퓨터공학과'));
    });

    test('빈 입력·정확히 일치하면 추천하지 않는다', () {
      expect(JobCatalog.suggest('  ', university: false), isEmpty);
      expect(JobCatalog.suggest('간호사', university: false), isEmpty);
    });

    test('개발자 외 여러 직군을 찾는다', () {
      List<String> job(String q) => JobCatalog.suggest(q, university: false);
      expect(job('간호'), contains('간호조무사'));
      expect(job('소방'), contains('소방공무원'));
      expect(job('요리'), containsAll(['요리사(셰프)', '제과제빵사']));
      expect(job('요리'), isNot(contains('호텔리어'))); // 관련 없는 직군은 끼지 않는다
      expect(job('은행'), contains('은행원'));
      expect(JobCatalog.jobs.length, greaterThan(300));
      expect(JobCatalog.jobs.toSet().length, JobCatalog.jobs.length); // 중복 없음
    });

    test('직무 이름에 없는 말도 직군 검색어로 찾는다', () {
      List<String> job(String q) => JobCatalog.suggest(q, university: false);
      expect(job('선생님'), contains('초등교사'));
      expect(job('디자인'), contains('UX 디자이너'));
      expect(job('마케팅'), contains('마케터'));
      expect(job('병원'), contains('의사'));
      expect(job('디자'), isNotEmpty); // 검색어 앞부분만 쳐도
    });

    test('띄어쓰기·대소문자는 무시한다', () {
      expect(JobCatalog.suggest('백엔드개발', university: false), contains('백엔드 개발자'));
      expect(JobCatalog.suggest('ux', university: false), contains('UX 디자이너'));
      expect(JobCatalog.suggest('백엔드개발자', university: false), isEmpty); // 사실상 일치
    });
  });

  group('질문별 AI 평가 파싱', () {
    test('questions 형식 — 요약·점수·잘한 점·아쉬운 점·모범 답변', () {
      const text = '''{"improvements":[{"title":"A","description":"a","evidenceMetric":"x"}],
        "questions":[{"summary":"요약1","score":104.6,"good":"좋음","improve":"보완","better":"STAR 답변"},null]}''';
      final fb = ClaudeApiService.parseFeedbackContent(text, 2);
      expect(fb.summaries, ['요약1', null]);
      final e = fb.evaluations.first!;
      expect(e.score, 100); // 0~100 으로 자른다
      expect((e.good, e.improve, e.betterAnswer), ('좋음', '보완', 'STAR 답변'));
      expect(fb.evaluations[1], isNull);
    });

    test('점수가 없으면 평가는 없고 요약만 쓴다', () {
      const text = '{"improvements":[],"questions":[{"summary":"요약만"}]}';
      final fb = ClaudeApiService.parseFeedbackContent(text, 1);
      expect(fb.summaries, ['요약만']);
      expect(fb.evaluations, [null]);
    });

    test('평가는 답변한 질문에만 붙는다', () {
      const q = InterviewQuestion(id: 'q', text: '질문', intent: '의도');
      final qa = [
        const QuestionAnswer(question: q, userAnswer: '답', answerDurationSeconds: 1),
        const QuestionAnswer(question: q, userAnswer: '', answerDurationSeconds: 1),
      ];
      const ev = AnswerEvaluation(score: 70);
      final r = ReportNotifier.withAiResults(qa, ['s', 's'], [ev, ev]);
      expect(r[0].evaluation?.score, 70);
      expect(r[1].evaluation, isNull);
    });
  });

  test('답변 점수 — AI 평가가 있으면 평균(미답변은 0점), 없으면 답변 비율', () {
    const q = InterviewQuestion(id: 'q', text: '질문', intent: '의도');
    final withEval = _report(DateTime(2026), [], qa: const [
      QuestionAnswer(
          question: q,
          userAnswer: '답',
          evaluation: AnswerEvaluation(score: 80),
          answerDurationSeconds: 1),
      QuestionAnswer(question: q, userAnswer: '', answerDurationSeconds: 1),
    ]);
    expect(ReportScores.from(withEval).answer, 40);

    final noEval = _report(DateTime(2026), [], qa: const [
      QuestionAnswer(question: q, userAnswer: '답', answerDurationSeconds: 1),
      QuestionAnswer(question: q, userAnswer: '', answerDurationSeconds: 1),
    ]);
    expect(ReportScores.from(noEval).answer, 50);
  });

  test('자주 나온 개선 포인트 — 많이 나온 순, 같으면 최근 것 먼저', () {
    final top = PracticeStats.frequentImprovements([
      _report(DateTime(2026, 1, 1), ['시선 유지', '답변 구체성']),
      _report(DateTime(2026, 1, 2), ['시선 유지', '말 속도']),
      _report(DateTime(2026, 1, 3), ['결론 먼저']),
    ]);
    expect(top.first, ('시선 유지', 2));
    expect(top[1].$1, '결론 먼저');
    expect(top.length, 4);
  });

  group('면접 진행', () {
    test('기본 질문 은행으로 시작하면 표시가 남고 질문 수가 맞다', () {
      final c = ProviderContainer(
          overrides: [claudeApiServiceProvider.overrideWithValue(_RecordingApi())]);
      addTearDown(c.dispose);
      c.read(interviewProvider.notifier).startWithQuestionBank(_input);
      final s = c.read(interviewProvider);
      expect(s.phase, InterviewPhase.inProgress);
      expect(s.fromQuestionBank, isTrue);
      expect(s.questions.length, 5);
    });

    test('꼬리 질문 요청에 선택한 면접관 스타일이 전달된다', () async {
      final api = _RecordingApi();
      final c = ProviderContainer(overrides: [claudeApiServiceProvider.overrideWithValue(api)]);
      addTearDown(c.dispose);
      final n = c.read(interviewProvider.notifier);
      await n.start(_input); // AI 실패 → 오류 상태
      expect(c.read(interviewProvider).errorMessage, isNotNull);
      n.startWithQuestionBank(_input);
      await n.nextQuestion('답변입니다');
      expect(api.lastFollowUpStyle, InterviewerStyle.pressure);
    });
  });

  group('저장', () {
    setUpAll(() async {
      await Hive.openBox<Map>('session_input', bytes: Uint8List(0));
      await Hive.openBox<Map>('reports', bytes: Uint8List(0));
    });

    test('면접관 스타일이 저장되고, 예전 입력값은 기본 면접관으로 읽힌다', () {
      final ds = SessionInputLocalDatasource();
      ds.save(_input);
      expect(ds.load()!.style, InterviewerStyle.pressure);
      Hive.box<Map>('session_input').put('last_input', {
        'type': 0,
        'position': 'p',
        'company': 'c',
        'selfIntroduction': 's',
      });
      expect(ds.load()!.style, InterviewerStyle.standard);
    });

    test('질문별 평가가 리포트와 함께 저장·복원된다', () {
      const q = InterviewQuestion(id: 'q', text: '질문', intent: '의도');
      final r = _report(DateTime(2026, 2, 1), ['A'], qa: const [
        QuestionAnswer(
          question: q,
          userAnswer: '답',
          evaluation: AnswerEvaluation(score: 77, good: 'g', improve: 'i', betterAnswer: 'b'),
          answerDurationSeconds: 3,
        ),
        QuestionAnswer(question: q, userAnswer: '', answerDurationSeconds: 0),
      ]);
      final ds = ReportLocalDatasource()..save(r);
      final loaded = ds.load(r.id)!;
      final e = loaded.qaList.first.evaluation!;
      expect((e.score, e.good, e.improve, e.betterAnswer), (77, 'g', 'i', 'b'));
      expect(loaded.qaList[1].evaluation, isNull);
    });
  });
}
