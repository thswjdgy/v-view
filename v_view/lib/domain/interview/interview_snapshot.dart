import '../session_setup/session_input.dart';
import 'interview_question.dart';

/// 진행 중인 면접의 저장 지점 (명세 6.4.3 강제 종료·크래시 후 복구).
/// 답변을 제출할 때마다 기기에 저장되고, 면접이 끝나면 지워진다.
class InterviewSnapshot {
  final SessionInput input;
  final List<InterviewQuestion> questions;
  final Map<String, String> answers;
  final Map<String, int> durations;

  /// 다음에 답할 질문 위치
  final int currentIndex;
  final int elapsedSeconds;
  final DateTime savedAt;

  const InterviewSnapshot({
    required this.input,
    required this.questions,
    required this.answers,
    required this.durations,
    required this.currentIndex,
    required this.elapsedSeconds,
    required this.savedAt,
  });

  /// 실제로 내용을 적은 답변 수
  int get answeredCount => answers.values.where((a) => a.trim().isNotEmpty).length;

  /// 복구할 가치가 있는지 — 답변이 하나 이상 있고 너무 오래되지 않은 기록
  bool isRecoverable(DateTime now) =>
      answeredCount > 0 && now.difference(savedAt) < const Duration(days: 3);

  /// 리포트용: 답을 제출한 질문만 남긴다
  List<InterviewQuestion> get submittedQuestions =>
      questions.where((q) => answers.containsKey(q.id)).toList();

  Map<String, dynamic> toMap() => {
        'input': {
          'type': input.type.index,
          'position': input.position,
          'company': input.company,
          'selfIntroduction': input.selfIntroduction,
          'questionCount': input.questionCount,
          'timerMinutes': input.timerMinutes,
          'style': input.style.index,
        },
        'questions': [
          for (final q in questions)
            {
              'id': q.id,
              'text': q.text,
              'intent': q.intent,
              'isFollowUp': q.isFollowUp,
              'parentQuestionId': q.parentQuestionId,
            },
        ],
        'answers': answers,
        'durations': durations,
        'currentIndex': currentIndex,
        'elapsedSeconds': elapsedSeconds,
        'savedAt': savedAt.toIso8601String(),
      };

  static InterviewSnapshot fromMap(Map raw) {
    final i = raw['input'] as Map;
    return InterviewSnapshot(
      input: SessionInput(
        type: InterviewType.values[i['type'] as int],
        position: i['position'] as String,
        company: i['company'] as String,
        selfIntroduction: i['selfIntroduction'] as String,
        questionCount: i['questionCount'] as int,
        timerMinutes: i['timerMinutes'] as int,
        style: InterviewerStyle.values[i['style'] as int],
      ),
      questions: [
        for (final q in (raw['questions'] as List).cast<Map>())
          InterviewQuestion(
            id: q['id'] as String,
            text: q['text'] as String,
            intent: q['intent'] as String,
            isFollowUp: q['isFollowUp'] as bool,
            parentQuestionId: q['parentQuestionId'] as String?,
          ),
      ],
      answers: (raw['answers'] as Map).cast<String, String>(),
      durations: (raw['durations'] as Map).cast<String, int>(),
      currentIndex: raw['currentIndex'] as int,
      elapsedSeconds: raw['elapsedSeconds'] as int,
      savedAt: DateTime.parse(raw['savedAt'] as String),
    );
  }
}
