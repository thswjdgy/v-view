class InterviewQuestion {
  final String id;
  final String text;
  final String intent;
  final bool isFollowUp;
  final String? parentQuestionId;

  const InterviewQuestion({
    required this.id,
    required this.text,
    required this.intent,
    this.isFollowUp = false,
    this.parentQuestionId,
  });
}

/// 질문 하나에 대한 AI 평가 (InterviewAI 앱의 답변별 피드백을 옮김)
class AnswerEvaluation {
  /// 0~100
  final int score;
  final String good;
  final String improve;

  /// 사용자의 경험을 STAR(상황·과제·행동·결과) 구조로 다듬은 모범 답변
  final String betterAnswer;

  const AnswerEvaluation({
    required this.score,
    this.good = '',
    this.improve = '',
    this.betterAnswer = '',
  });
}

class QuestionAnswer {
  final InterviewQuestion question;
  final String userAnswer;
  final String? aiSummary;
  final AnswerEvaluation? evaluation;
  final int answerDurationSeconds;

  const QuestionAnswer({
    required this.question,
    required this.userAnswer,
    this.aiSummary,
    this.evaluation,
    required this.answerDurationSeconds,
  });
}
