import '../data/local/history/history_local_datasource.dart';
import '../data/local/report/report_local_datasource.dart';
import '../data/local/settings/settings_local_datasource.dart';
import '../domain/gaze/gaze_metrics.dart';
import '../domain/history/session_history.dart';
import '../domain/interview/interview_question.dart';
import '../domain/report/session_report.dart';
import '../domain/session_setup/session_input.dart';

/// 발표·시연용 데모 모드. 빌드할 때만 켤 수 있다:
///   flutter run -d chrome --dart-define=VVIEW_DEMO=true
///
/// - 로그인·회원가입은 이 PC 브라우저에만 저장하는 계정을 쓴다 ([LocalAuthService], 서버 없음)
/// - AI 대신 기기 안의 예시 응답을 쓴다 (비용·외부 전송 없음, [DemoApiService])
/// - 체험 계정(demo@v-view.app)에 연습 기록 4개를 넣어 둔다. 새로 가입한 계정은 빈 기록으로 시작
/// 일반 빌드에서는 false 로 컴파일되어 아무 영향이 없다.
const kDemoMode = bool.fromEnvironment('VVIEW_DEMO');

/// 기록이 비어 있을 때만 예시 기록·리포트를 넣는다.
void seedDemoData() {
  final history = HistoryLocalDatasource();
  SettingsLocalDatasource().setOnboardingSeen(true);
  if (history.loadAll().isNotEmpty) return;

  final reports = ReportLocalDatasource();
  final now = DateTime.now();
  const samples = [
    // (며칠 전, 유형, 직무, 회사, 응시율, 분산 횟수, 분산 시간, 개선 포인트, 점수)
    (3, InterviewType.job, '백엔드 개발자', '네이버', 58.0, 9, 31.5, ['화면 응시 유지', '답변 구체성'], 55),
    (2, InterviewType.personality, '백엔드 개발자', '카카오', 66.0, 6, 18.2, ['화면 응시 유지', '결론 먼저 말하기'], 63),
    (1, InterviewType.job, '백엔드 개발자', '토스', 74.0, 4, 9.6, ['답변 구체성', '결론 먼저 말하기'], 71),
    (0, InterviewType.job, '백엔드 개발자', '당근', 83.0, 2, 4.1, ['수치로 성과 말하기'], 82),
  ];

  for (final (daysAgo, type, position, company, gaze, count, secs, titles, score) in samples) {
    final id = 'demo_$daysAgo';
    final createdAt = now.subtract(Duration(days: daysAgo, hours: 2));
    final qa = [
      QuestionAnswer(
        question: const InterviewQuestion(
            id: 'q1', text: 'Spring Boot로 진행한 프로젝트에서 맡은 역할을 설명해 주세요.', intent: '직무 경험'),
        userAnswer: '졸업 프로젝트에서 주문 서버를 맡았습니다. JPA로 주문과 결제 도메인을 설계했고, '
            '트래픽이 몰릴 때 느려지는 문제를 찾기 위해 쿼리 로그를 분석했습니다. N+1 문제를 페치 조인으로 고치고 '
            '인덱스를 추가해 응답 시간을 줄였고, 이 과정을 팀 위키에 정리해 공유했습니다.',
        aiSummary: '주문 서버 설계와 쿼리 개선으로 응답 시간을 줄인 경험을 말했어요.',
        evaluation: AnswerEvaluation(
          score: score,
          good: '맡은 역할과 사용 기술을 분명하게 말했어요.',
          improve: '응답 시간이 얼마나 줄었는지 수치가 빠져 있어요.',
          betterAnswer: '주문 트래픽이 몰릴 때 응답이 2초 넘게 걸리는 문제가 있었습니다(상황). '
              '주문 서버 담당으로 이를 1초 안으로 줄여야 했고(과제), N+1 쿼리를 찾아 페치 조인과 인덱스로 고쳤습니다(행동). '
              '그 결과 평균 응답 시간을 2.1초에서 0.6초로 줄였습니다(결과).',
        ),
        answerDurationSeconds: 95,
      ),
      QuestionAnswer(
        question: const InterviewQuestion(
            id: 'q2', text: '팀원과 의견이 달랐던 경험이 있나요?', intent: '협업 능력'),
        userAnswer: '코드 리뷰에서 팀원과 변수 이름과 함수 길이 기준이 달라 리뷰가 자주 길어졌습니다. '
            '회의를 열어 서로의 기준을 들어 보고, 꼭 지킬 항목만 담은 체크리스트를 함께 만들어 적용했습니다.',
        aiSummary: '리뷰 기준 차이를 체크리스트로 합의해 해결했어요.',
        evaluation: AnswerEvaluation(
          score: score + 4 > 100 ? 100 : score + 4,
          good: '갈등을 구체적인 합의 방법으로 풀어낸 점이 좋아요.',
          improve: '그 뒤 리뷰 속도나 품질이 어떻게 달라졌는지 덧붙이면 좋아요.',
        ),
        answerDurationSeconds: 70,
      ),
    ];
    reports.save(SessionReport(
      id: id,
      createdAt: createdAt,
      interviewType: type,
      gazeMetrics: GazeMetrics(
        gazeRate: gaze,
        distractionCount: count,
        totalDistractionSeconds: secs,
        maxDistractionSeconds: secs / 3,
      ),
      qaList: qa,
      totalQuestions: qa.length,
      totalDurationSeconds: 420 + daysAgo * 30,
      improvementPoints: [
        for (final t in titles)
          ImprovementPoint(
            title: t,
            description: _demoAdvice[t] ?? '이 부분을 의식하며 다시 연습해 보세요.',
            evidenceMetric: t.contains('응시') ? '화면 응시율 ${gaze.toStringAsFixed(0)}%' : '질문별 답변 점수',
          ),
      ],
    ));
    history.save(SessionHistoryItem(
      id: id,
      createdAt: createdAt,
      interviewType: type,
      position: position,
      company: company,
      gazeRate: gaze,
      distractionCount: count,
      totalDistractionSeconds: secs,
      totalQuestions: qa.length,
      totalDurationSeconds: 420 + daysAgo * 30,
    ));
  }
}

/// 예시 기록의 개선 포인트 설명 (실제 AI 피드백처럼 읽히는 문장)
const _demoAdvice = {
  '화면 응시 유지': '답변 중간에 시선이 자주 아래로 내려갔어요. 카메라 렌즈를 면접관의 눈이라고 생각하고 문장 끝까지 바라보세요.',
  '답변 구체성': '경험은 좋지만 무엇을 했는지가 추상적이에요. 맡은 일과 쓴 방법을 한두 가지 구체적으로 말해 보세요.',
  '결론 먼저 말하기': '배경 설명이 길어 핵심이 늦게 나와요. 첫 문장에 결론을 말하고 근거를 이어 붙이세요.',
  '수치로 성과 말하기': '"줄였다", "늘렸다" 대신 몇 퍼센트, 몇 초처럼 숫자로 말하면 설득력이 커져요.',
};
