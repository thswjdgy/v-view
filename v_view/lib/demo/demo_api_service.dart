import '../data/remote/ai/claude_api_service.dart';
import '../domain/gaze/gaze_metrics.dart';
import '../domain/interview/interview_question.dart';
import '../domain/report/session_report.dart';
import '../domain/session_setup/session_input.dart';

/// 데모 모드용 AI — OpenAI 를 부르지 않고 입력을 반영한 예시 응답을 돌려준다.
class DemoApiService extends ClaudeApiService {
  static const _think = Duration(milliseconds: 1400);

  @override
  Future<List<InterviewQuestion>> generateQuestions(SessionInput input) async {
    await Future<void>.delayed(_think);
    final pos = input.position.trim().isEmpty ? '지원 직무' : input.position.trim();
    final org = input.company.trim().isEmpty ? '저희' : input.company.trim();
    final all = [
      InterviewQuestion(
          id: 'q1', text: '자기소개서에 쓴 프로젝트에서 $pos로서 맡은 역할을 구체적으로 말씀해 주세요.', intent: '직무 경험'),
      InterviewQuestion(id: 'q2', text: '$org에 지원한 이유와 입사 후 하고 싶은 일은 무엇인가요?', intent: '지원 동기'),
      const InterviewQuestion(
          id: 'q3', text: '팀원과 의견이 달랐던 경험과 그것을 어떻게 해결했는지 말씀해 주세요.', intent: '협업 능력'),
      const InterviewQuestion(id: 'q4', text: '가장 크게 실패했던 경험과 거기서 배운 점은 무엇인가요?', intent: '성장 가능성'),
      InterviewQuestion(id: 'q5', text: '$pos에게 가장 중요한 역량은 무엇이라고 생각하나요?', intent: '직무 이해도'),
      const InterviewQuestion(id: 'q6', text: '최근 관심 있게 공부한 기술이나 주제가 있나요?', intent: '학습 의지'),
      const InterviewQuestion(id: 'q7', text: '마지막으로 하고 싶은 말이 있나요?', intent: '마무리·태도'),
    ];
    return all.take(input.questionCount).toList();
  }

  @override
  Future<InterviewQuestion?> generateFollowUp({
    required InterviewQuestion question,
    required String userAnswer,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    // 첫 질문의 답이 짧으면 한 번 파고든다 (꼬리 질문 시연)
    if (question.id != 'q1' || userAnswer.length > 60) return null;
    return InterviewQuestion(
      id: 'fu_q1',
      text: style == InterviewerStyle.pressure
          ? '방금 답변은 결과가 안 보입니다. 숫자로 증명할 수 있는 성과가 있나요?'
          : '그 결과 어떤 성과가 있었는지 수치로 말씀해 주실 수 있나요?',
      intent: '성과 검증',
      isFollowUp: true,
      parentQuestionId: question.id,
    );
  }

  @override
  Future<AiFeedback> generateFeedback({
    required List<QuestionAnswer> qaList,
    required GazeMetrics gazeMetrics,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async {
    await Future<void>.delayed(_think);
    int scoreOf(String a) => (45 + a.trim().length ~/ 2).clamp(40, 92);
    return AiFeedback(
      improvements: [
        const ImprovementPoint(
          title: '수치로 성과 말하기',
          description: '"줄였다", "늘렸다" 대신 몇 퍼센트·몇 초처럼 숫자로 말하면 설득력이 커져요.',
          evidenceMetric: '질문별 답변 점수',
        ),
        const ImprovementPoint(
          title: '결론 먼저 말하기',
          description: '첫 문장에 핵심 답을 말하고 근거를 이어 붙이면 면접관이 따라오기 쉬워요.',
          evidenceMetric: '답변 구조',
        ),
        // 시선을 측정하지 못했으면 시선을 지적하지 않고 측정 환경을 안내한다 (실제 AI 프롬프트와 같은 규칙)
        if (gazeMetrics.quality == GazeQuality.unavailable)
          const ImprovementPoint(
            title: '시선 측정 환경 점검',
            description: '얼굴이 잘 잡히지 않아 이번에는 시선을 측정하지 못했어요. 밝은 곳에서 카메라를 눈높이 정면에 두고 다시 연습해 보세요.',
            evidenceMetric: '얼굴 감지율 낮음',
          )
        else
          ImprovementPoint(
            title: '화면 응시 유지',
            description: '답변 도중 시선이 아래로 내려가는 구간이 있었어요. 카메라 렌즈를 면접관의 눈이라고 생각해 보세요.',
            evidenceMetric: '시선 분산 ${gazeMetrics.distractionCount}회',
          ),
      ],
      summaries: [
        for (final qa in qaList)
          qa.userAnswer.trim().isEmpty ? null : '"${_short(qa.userAnswer)}" — 핵심 경험을 중심으로 답했어요.',
      ],
      evaluations: [
        for (final qa in qaList)
          qa.userAnswer.trim().isEmpty
              ? null
              : AnswerEvaluation(
                  score: scoreOf(qa.userAnswer),
                  good: '질문 의도에 맞는 경험을 골라 답했어요.',
                  improve: '행동의 결과를 숫자로 보여주면 더 좋아요.',
                  betterAnswer: '(상황) 어떤 문제가 있었는지 한 문장으로 말하고, (과제) 내가 맡은 목표를 밝힌 뒤, '
                      '(행동) 구체적으로 무엇을 했는지 2가지 정도, (결과) 수치로 마무리해 보세요.',
                ),
      ],
    );
  }

  static String _short(String s) {
    final t = s.trim();
    return t.length <= 24 ? t : '${t.substring(0, 24)}…';
  }
}
