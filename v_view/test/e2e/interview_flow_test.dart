import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/data/local/history/history_local_datasource.dart';
import 'package:v_view/data/remote/ai/claude_api_service.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';
import 'package:v_view/domain/interview/interview_question.dart';
import 'package:v_view/domain/interview/interview_snapshot.dart';
import 'package:v_view/domain/report/session_report.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/state/gaze/gaze_provider.dart';
import 'package:v_view/state/interview/interview_provider.dart';
import 'package:v_view/state/interview/interview_snapshot_provider.dart';
import 'package:v_view/state/session_setup/session_setup_provider.dart';
import 'package:v_view/theme/app_theme.dart';
import 'package:v_view/ui/home/widgets/recovery_card.dart';
import 'package:v_view/ui/interview/interview_screen.dart';
import 'package:v_view/ui/questions/question_list_screen.dart';
import 'package:v_view/ui/report/report_screen.dart';

import '../helpers/finders.dart';

/// 네트워크 없이 정해진 답을 주는 AI
class _FakeAi extends Fake implements ClaudeApiService {
  int feedbackCalls = 0;

  @override
  Future<List<InterviewQuestion>> generateQuestions(SessionInput input) async => const [
        InterviewQuestion(id: 'q1', text: '자기소개를 해 주세요.', intent: '첫인상'),
        InterviewQuestion(id: 'q2', text: '지원 동기는 무엇인가요?', intent: '지원 동기'),
      ];

  @override
  Future<InterviewQuestion?> generateFollowUp({
    required InterviewQuestion question,
    required String userAnswer,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async =>
      null;

  @override
  Future<AiFeedback> generateFeedback({
    required List<QuestionAnswer> qaList,
    required GazeMetrics gazeMetrics,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async {
    feedbackCalls++;
    return AiFeedback(
      improvements: const [
        ImprovementPoint(title: '결론 먼저 말하기', description: '두괄식으로', evidenceMetric: '답변 구조'),
      ],
      summaries: [for (final qa in qaList) qa.userAnswer.isEmpty ? null : '요약: ${qa.userAnswer}'],
      evaluations: [
        for (final qa in qaList)
          qa.userAnswer.isEmpty ? null : const AnswerEvaluation(score: 80, good: '좋아요'),
      ],
    );
  }
}

const _input = SessionInput(
  type: InterviewType.job,
  position: '백엔드 개발자',
  company: '브이뷰',
  selfIntroduction: 'Spring Boot 프로젝트 경험',
);

/// 화면 전환이 시작되도록 한 프레임 진행한 뒤 [ms] 만큼 시간을 흘린다.
/// (마스코트가 계속 움직여 pumpAndSettle 은 끝나지 않는다)
Future<void> _settle(WidgetTester tester, [int ms = 600]) async {
  await tester.pump();
  await tester.pump(Duration(milliseconds: ms));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    final empty = Uint8List(0);
    await Future.wait([
      Hive.openBox<Map>('sessions', bytes: empty),
      Hive.openBox<Map>('reports', bytes: empty),
      Hive.openBox<Map>('history', bytes: empty),
      Hive.openBox<Map>('session_input', bytes: empty),
      Hive.openBox('settings', bytes: empty),
    ]);
    // 테스트에서는 질문 읽기(TTS)를 끈다
    Hive.box('settings').put('question_voice', false);
    // 권한 플러그인: 카메라·마이크 모두 허용된 기기처럼 응답 (1 = granted)
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => switch (call.method) {
        'checkPermissionStatus' => 1,
        'requestPermissions' => {for (final p in call.arguments as List) p: 1},
        _ => null,
      },
    );
  });

  tearDown(() {
    HistoryLocalDatasource().deleteAll();
    Hive.box<Map>('sessions').clear();
  });

  testWidgets('질문 생성 → 면접 → 답변 제출 → 리포트 생성·기록 저장', (tester) async {
    final ai = _FakeAi();
    final container = ProviderContainer(overrides: [
      claudeApiServiceProvider.overrideWithValue(ai),
      sessionInputProvider.overrideWith((ref) => SessionInputNotifier(_input)),
    ]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.light, home: const QuestionListScreen()),
    ));
    await _settle(tester, 1500);
    expect(findText('AI가 만든 면접 질문'), findsOneWidget);
    expect(findText('자기소개를 해 주세요.'), findsOneWidget);

    // 전체 면접 시작
    await tester.tap(findText('전체 면접 시작하기'));
    await _settle(tester, 1500);
    expect(find.byType(InterviewScreen), findsOneWidget);
    expect(findText('자기소개를 해 주세요.'), findsOneWidget);
    // 카메라를 기다리지 않고 타이머가 바로 돈다
    expect(findTextContaining('01:5'), findsOneWidget);
    // 테스트 환경엔 카메라가 응답하지 않으니 제한 시간(8초) 뒤 안내 배너가 뜬다
    await tester.pump(const Duration(seconds: 9));
    await tester.pump();
    expect(findTextContaining('시선 분석이 꺼졌어요'), findsOneWidget);

    // 첫 답변 제출 → 다음 질문, 복구 지점 저장
    await tester.enterText(find.byType(TextField), '백엔드 개발자 손정효입니다.');
    await tester.tap(findText('다음 질문'));
    await _settle(tester);
    expect(findText('지원 동기는 무엇인가요?'), findsOneWidget);
    final snap = container.read(interviewSnapshotProvider);
    expect(snap?.answeredCount, 1);
    expect(snap?.currentIndex, 1);

    // 마지막 질문 답하고 완료 → 리포트
    await tester.enterText(find.byType(TextField), '서비스 성장에 기여하고 싶습니다.');
    await tester.tap(findText('완료'));
    await _settle(tester, 2000);
    expect(find.byType(ReportScreen), findsOneWidget);
    expect(ai.feedbackCalls, 1);
    expect(findText('세부 평가 지표'), findsOneWidget);
    // 카메라가 없었으므로 시선은 "측정 불가" — 0% 대신 "—" 로 보이고 총점에서 빠진다
    expect(findText('측정 불가'), findsOneWidget);
    expect(findText('—'), findsWidgets);
    expect(HistoryLocalDatasource().loadAll().single.gazeMeasured, isFalse);

    // 면접이 끝나면 복구 지점은 지워지고 기록은 저장된다
    expect(container.read(interviewSnapshotProvider), isNull);
    final history = HistoryLocalDatasource().loadAll();
    expect(history.single.position, '백엔드 개발자');
    expect(history.single.totalQuestions, 2);
  });

  testWidgets('질문 하나 연습 → 리포트 → 다시 연습하기 가 오류 없이 이어진다', (tester) async {
    final container = ProviderContainer(overrides: [
      claudeApiServiceProvider.overrideWithValue(_FakeAi()),
      sessionInputProvider.overrideWith((ref) => SessionInputNotifier(_input)),
    ]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.light, home: const QuestionListScreen()),
    ));
    await _settle(tester, 1500);

    // Q1 만 골라 연습
    await tester.tap(findText('연습하기').first);
    await _settle(tester, 1500);
    expect(find.byType(InterviewScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 9)); // 카메라 대기 제한 시간 지나기

    await tester.enterText(find.byType(TextField), '백엔드 개발자입니다.');
    await tester.tap(findText('완료'));
    await _settle(tester, 2000);
    expect(find.byType(ReportScreen), findsOneWidget);

    // 리포트에서 바로 다시 연습 → 새 면접 준비 화면 (시선 상태 초기화)
    await tester.tap(findText('다시 연습하기'));
    await _settle(tester, 1500);
    expect(tester.takeException(), isNull);
    expect(findText('자기소개서 입력'), findsOneWidget);
    // 이전 세션의 입력·질문·시선 데이터는 비워진 채로 시작
    expect(container.read(sessionInputProvider).position, isEmpty);
    expect(container.read(interviewProvider).questions, isEmpty);
    expect(container.read(gazeProvider).frames, isEmpty);
  });

  testWidgets('강제 종료 후 — 복구 카드에서 지금까지 답변으로 리포트 만들기', (tester) async {
    final ai = _FakeAi();
    // 앱이 꺼지기 전 저장된 지점: 2문항 중 1개 답변
    final snapshot = InterviewSnapshot(
      input: _input,
      questions: const [
        InterviewQuestion(id: 'q1', text: '자기소개를 해 주세요.', intent: '첫인상'),
        InterviewQuestion(id: 'q2', text: '지원 동기는 무엇인가요?', intent: '지원 동기'),
      ],
      answers: const {'q1': '백엔드 개발자입니다.'},
      durations: const {'q1': 42},
      currentIndex: 1,
      elapsedSeconds: 50,
      savedAt: DateTime.now().subtract(const Duration(hours: 1)),
    );
    Hive.box<Map>('sessions').put('in_progress', snapshot.toMap());

    final container = ProviderContainer(overrides: [
      claudeApiServiceProvider.overrideWithValue(ai),
    ]);
    addTearDown(container.dispose);

    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: SingleChildScrollView(child: RecoveryCard())),
      ),
    ));
    await _settle(tester);
    expect(findText('끝내지 못한 면접이 있어요'), findsOneWidget);
    expect(findTextContaining('답변 1개 저장됨'), findsOneWidget);
    expect(findText('이어서 면접'), findsOneWidget);

    await tester.tap(findText('리포트 만들기'));
    await _settle(tester, 2000);
    expect(find.byType(ReportScreen), findsOneWidget);
    expect(ai.feedbackCalls, 1);

    // 답한 질문만 리포트에 들어가고, 복구 지점은 지워진다
    final history = HistoryLocalDatasource().loadAll();
    expect(history.single.totalQuestions, 1);
    expect(container.read(interviewSnapshotProvider), isNull);
    expect(Hive.box<Map>('sessions').get('in_progress'), isNull);
  });

  testWidgets('두 번째 리포트 화면 첫 프레임에 지난 리포트가 보이지 않는다 (VV-01 유형)', (tester) async {
    final container = ProviderContainer(overrides: [
      claudeApiServiceProvider.overrideWithValue(_FakeAi()),
      sessionInputProvider.overrideWith((ref) => SessionInputNotifier(_input)),
    ]);
    addTearDown(container.dispose);
    final notifier = container.read(interviewProvider.notifier);
    notifier.startWithQuestionBank(_input);
    notifier.finish();

    Widget app() => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(theme: AppTheme.light, home: const ReportScreen()),
        );
    // 첫 번째 리포트 완성
    await tester.pumpWidget(app());
    await _settle(tester, 2000);
    expect(findText('세부 평가 지표'), findsOneWidget);

    // 화면을 닫고 새 리포트 화면을 연다 → 첫 프레임은 "정리 중" 이어야 한다
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    expect(findText('세부 평가 지표'), findsNothing);
    expect(findTextContaining('피드백을 정리하고'), findsOneWidget);
    await _settle(tester, 2000);
    expect(findText('세부 평가 지표'), findsOneWidget);
  });

  test('저장 지점 직렬화 왕복', () {
    final s = InterviewSnapshot(
      input: _input.copyWith(style: InterviewerStyle.executive, questionCount: 5),
      questions: const [
        InterviewQuestion(id: 'q1', text: 't', intent: 'i'),
        InterviewQuestion(id: 'f1', text: 'ft', intent: 'fi', isFollowUp: true, parentQuestionId: 'q1'),
      ],
      answers: const {'q1': 'a'},
      durations: const {'q1': 3},
      currentIndex: 1,
      elapsedSeconds: 9,
      savedAt: DateTime(2026, 12, 1, 9),
    );
    final r = InterviewSnapshot.fromMap(s.toMap());
    expect(r.input.style, InterviewerStyle.executive);
    expect(r.input.questionCount, 5);
    expect(r.questions[1].parentQuestionId, 'q1');
    expect(r.answers, {'q1': 'a'});
    expect(r.submittedQuestions.map((q) => q.id), ['q1']);
    expect(r.isRecoverable(DateTime(2026, 12, 2)), isTrue);
    expect(r.isRecoverable(DateTime(2026, 12, 5)), isFalse); // 3일 지나면 버림
  });
}
