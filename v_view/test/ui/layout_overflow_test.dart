import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';
import 'package:v_view/domain/history/session_history.dart';
import 'package:v_view/domain/interview/interview_question.dart';
import 'package:v_view/domain/report/session_report.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/theme/app_theme.dart';
import 'package:v_view/ui/common/error_display.dart';
import 'package:v_view/ui/history/widgets/history_card.dart';
import 'package:v_view/ui/onboarding/onboarding_screen.dart';
import 'package:v_view/ui/report/widgets/report_view.dart';
import 'package:v_view/widgets/v_view_card.dart';

import '../helpers/finders.dart';

/// 작은 폰(320×568) + 앱이 허용하는 최대 글꼴 배율(1.3)에서
/// 글씨가 넘쳐 RenderFlex overflow 가 나지 않는지 확인한다.
/// overflow 는 FlutterError 로 보고되어 테스트를 실패시킨다.
const _smallPhone = Size(320, 568);
const _maxTextScale = 1.3;

Future<void> _pump(WidgetTester tester, Widget child, {bool scroll = true}) async {
  tester.view.physicalSize = _smallPhone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    child: MaterialApp(
      theme: AppTheme.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(_maxTextScale)),
        child: c!,
      ),
      home: Scaffold(
        body: scroll
            ? SingleChildScrollView(padding: const EdgeInsets.all(20), child: child)
            : child,
      ),
    ),
  ));
  // 등장 애니메이션(animate_do)·진행바 트윈이 끝날 때까지
  await tester.pump(const Duration(seconds: 3));
}

const _longIntent = '지원 동기와 직무 적합성, 협업 경험을 함께 확인하는 질문';

SessionReport _report({GazeQuality quality = GazeQuality.reference}) => SessionReport(
      id: 'r1',
      createdAt: DateTime(2026, 11, 24),
      interviewType: InterviewType.university,
      gazeMetrics: GazeMetrics(
        gazeRate: 100,
        distractionCount: 12,
        totalDistractionSeconds: 123.4,
        maxDistractionSeconds: 45.6,
        quality: quality,
      ),
      qaList: [
        QuestionAnswer(
          question: const InterviewQuestion(
            id: 'q1',
            text: '가장 어려웠던 프로젝트 경험과 그때 팀에서 맡았던 역할, 그리고 갈등을 어떻게 해결했는지 구체적으로 말씀해 주세요.',
            intent: _longIntent,
          ),
          userAnswer: '저는 졸업 프로젝트에서 백엔드를 맡았고 일정이 밀렸을 때 우선순위를 다시 정했습니다.',
          answerDurationSeconds: 125,
          evaluation: const AnswerEvaluation(
            score: 72,
            good: '맡은 역할과 대처 과정을 순서대로 설명해 흐름이 자연스러웠어요.',
            improve: '일정이 얼마나 단축됐는지 같은 결과 수치가 빠져 설득력이 약해요.',
            betterAnswer: '졸업 프로젝트에서 백엔드를 맡았을 때 마감 2주 전 일정이 밀렸습니다(상황). '
                '핵심 기능부터 끝내야 했고(과제), 기능을 3단계 우선순위로 나눠 팀과 재조정했습니다(행동). '
                '그 결과 마감 3일 전에 핵심 기능을 배포했습니다(결과).',
          ),
          aiSummary: '졸업 프로젝트 백엔드 담당으로 일정 지연 시 우선순위를 재조정해 문제를 해결했다는 답변입니다. 구체적인 수치가 있으면 더 좋아요.',
        ),
        QuestionAnswer(
          question: const InterviewQuestion(
            id: 'q2',
            text: '어떤 데이터베이스를 사용했나요?',
            intent: '기술 이해도',
            isFollowUp: true,
            parentQuestionId: 'q1',
          ),
          userAnswer: '',
          answerDurationSeconds: 0,
        ),
      ],
      totalQuestions: 12,
      totalDurationSeconds: 3725,
      improvementPoints: const [
        ImprovementPoint(
          title: '화면 응시 유지',
          description: '답변 도중 시선이 자주 아래로 내려갔어요. 카메라 렌즈를 면접관의 눈이라고 생각해 보세요.',
          evidenceMetric: '시선 분산 12회 · 최장 45.6초',
        ),
        ImprovementPoint(
          title: '답변 구체성',
          description: '수치나 결과를 함께 말하면 설득력이 높아져요.',
          evidenceMetric: '답변 평균 길이',
        ),
      ],
      isAiFeedbackAvailable: false,
    );

void main() {
  testWidgets('리포트 화면 — 긴 텍스트·참고용 배너·Q&A 펼침에서도 넘치지 않는다', (tester) async {
    await _pump(tester, ReportView(report: _report()));
    expect(findText('세부 평가 지표'), findsOneWidget);

    // Q&A 카드를 펼쳐도 넘치지 않는지
    await tester.ensureVisible(findTextContaining('가장 어려웠던'));
    await tester.tap(findTextContaining('가장 어려웠던'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('리포트 화면 — 지난 연습 대비·추이 그래프', (tester) async {
    final history = [
      for (var i = 0; i < 4; i++)
        SessionHistoryItem(
          id: 'p$i',
          createdAt: DateTime(2026, 11, 20 + i),
          interviewType: InterviewType.job,
          position: 'p',
          company: 'c',
          gazeRate: 55.0 + i * 10,
          distractionCount: 9 - i,
          totalDistractionSeconds: 120.0 - i * 20,
          totalQuestions: 5,
          totalDurationSeconds: 600,
        ),
    ];
    await _pump(tester, ReportView(report: _report(), history: history));
    expect(findText('지난 연습 대비'), findsOneWidget);
    expect(findText('최근 시선 지표 추이'), findsOneWidget);

    // 그래프 지표를 바꿔도 넘치지 않는지
    await tester.ensureVisible(findText('분산 시간').last);
    await tester.tap(findText('분산 시간').last);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('리포트 화면 — 첫 연습이면 비교 대신 안내', (tester) async {
    await _pump(tester, ReportView(report: _report()));
    expect(findTextContaining('첫 연습이에요'), findsOneWidget);
  });

  testWidgets('리포트 화면 — 측정 불가 상태', (tester) async {
    await _pump(tester, ReportView(report: _report(quality: GazeQuality.unavailable)));
    expect(findText('측정 불가'), findsOneWidget); // 시선 집중도 배지
    expect(findTextContaining('측정 불가 —'), findsOneWidget); // 안내 배너
  });

  testWidgets('기록 카드 — 긴 회사·직무명', (tester) async {
    await _pump(
      tester,
      HistoryCard(
        item: SessionHistoryItem(
          id: 'h1',
          createdAt: DateTime(2026, 11, 24),
          interviewType: InterviewType.personality,
          position: '프론트엔드 및 모바일 애플리케이션 개발자',
          company: '아주 긴 이름을 가진 주식회사 브이뷰 테크놀로지',
          gazeRate: 88,
          distractionCount: 2,
          totalQuestions: 7,
          totalDurationSeconds: 900,
        ),
      ),
    );
    expect(findText('인성 면접'), findsOneWidget);
  });

  testWidgets('칩 — 좁은 공간의 긴 라벨은 말줄임 처리된다', (tester) async {
    await _pump(
      tester,
      const Row(
        children: [
          VViewChip(label: 'Q1', selected: true),
          SizedBox(width: 8),
          Flexible(child: VViewChip(label: _longIntent, icon: Icons.track_changes_rounded)),
        ],
      ),
    );
    final text = tester.widget<Text>(findText(_longIntent));
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('오류 화면', (tester) async {
    await _pump(
      tester,
      ErrorDisplay(
        message: '네트워크 연결이 불안정해요. 와이파이나 모바일 데이터를 확인한 뒤 다시 시도해 주세요.',
        onRetry: () {},
      ),
    );
    expect(findText('다시 시도'), findsOneWidget);
  });

  testWidgets('온보딩 — 작은 화면에서 일러스트가 줄어들어 넘치지 않는다', (tester) async {
    await _pump(tester, const OnboardingScreen(), scroll: false);
    expect(findText('건너뛰기'), findsOneWidget);
  });
}
