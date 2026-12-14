import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/interview/interview_question.dart';
import '../../domain/interview/question_bank.dart';
import '../../domain/session_setup/session_input.dart';
import '../../config/app_config.dart';
import '../../data/remote/ai/claude_api_service.dart';
import '../../domain/interview/interview_snapshot.dart';
import 'interview_snapshot_provider.dart';

enum InterviewPhase { idle, loadingQuestions, inProgress, paused, finished }

class InterviewState {
  final InterviewPhase phase;
  final List<InterviewQuestion> questions;
  final int currentIndex;
  final Map<String, String> userAnswers;

  /// 질문 id → 답변에 쓴 시간(초). 리포트 Q&A 요약에 표시.
  final Map<String, int> answerDurations;
  final int timerSeconds;
  final int elapsedSeconds;

  /// 현재 질문이 시작된 시점의 elapsedSeconds (답변 시간 계산용)
  final int questionStartedAt;

  /// AI 대신 기본 질문 은행으로 만든 세션인지
  final bool fromQuestionBank;
  final String? errorMessage;

  const InterviewState({
    this.phase = InterviewPhase.idle,
    this.questions = const [],
    this.currentIndex = 0,
    this.userAnswers = const {},
    this.answerDurations = const {},
    this.timerSeconds = 120,
    this.elapsedSeconds = 0,
    this.questionStartedAt = 0,
    this.fromQuestionBank = false,
    this.errorMessage,
  });

  InterviewState copyWith({
    InterviewPhase? phase,
    List<InterviewQuestion>? questions,
    int? currentIndex,
    Map<String, String>? userAnswers,
    Map<String, int>? answerDurations,
    int? timerSeconds,
    int? elapsedSeconds,
    int? questionStartedAt,
    bool? fromQuestionBank,
    String? errorMessage,
  }) {
    return InterviewState(
      phase: phase ?? this.phase,
      questions: questions ?? this.questions,
      currentIndex: currentIndex ?? this.currentIndex,
      userAnswers: userAnswers ?? this.userAnswers,
      answerDurations: answerDurations ?? this.answerDurations,
      timerSeconds: timerSeconds ?? this.timerSeconds,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      questionStartedAt: questionStartedAt ?? this.questionStartedAt,
      fromQuestionBank: fromQuestionBank ?? this.fromQuestionBank,
      errorMessage: errorMessage,
    );
  }

  InterviewQuestion? get currentQuestion =>
      questions.isEmpty ? null : questions[currentIndex];

  bool get isLastQuestion => currentIndex >= questions.length - 1;

  /// 현재 질문에 머문 시간(초)
  int get currentQuestionSeconds => elapsedSeconds - questionStartedAt;
}

final claudeApiServiceProvider = Provider((_) => ClaudeApiService());

final interviewProvider =
    StateNotifierProvider<InterviewNotifier, InterviewState>((ref) {
  return InterviewNotifier(
    ref.read(claudeApiServiceProvider),
    ref.read(interviewSnapshotProvider.notifier),
  );
});

class InterviewNotifier extends StateNotifier<InterviewState> {
  final ClaudeApiService _api;

  /// 답변마다 진행 상태를 저장해 강제 종료 후 복구할 수 있게 한다 (없으면 저장 안 함)
  final InterviewSnapshotNotifier? _snapshots;

  /// 지금 진행 중인 세션의 입력값 (저장 지점에 함께 남긴다)
  SessionInput? _input;

  InterviewNotifier(this._api, [this._snapshots]) : super(const InterviewState());

  /// 꼬리 질문 생성에 쓰는 면접관 스타일 (start 할 때 정해진다)
  InterviewerStyle _style = InterviewerStyle.standard;

  Future<void> start(SessionInput input) async {
    _style = input.style;
    _input = input;
    state = state.copyWith(phase: InterviewPhase.loadingQuestions);
    try {
      final questions = await _api.generateQuestions(input);
      state = state.copyWith(
        phase: InterviewPhase.inProgress,
        questions: questions,
        currentIndex: 0,
        userAnswers: const {},
        answerDurations: const {},
        elapsedSeconds: 0,
        questionStartedAt: 0,
        fromQuestionBank: false,
      );
    } on MissingApiKeyException {
      state = state.copyWith(
        phase: InterviewPhase.idle,
        errorMessage: MissingApiKeyException.userMessage,
      );
    } on Exception catch (_) {
      state = state.copyWith(
        phase: InterviewPhase.idle,
        errorMessage: '질문 생성에 실패했습니다. 네트워크를 확인하고 다시 시도해주세요.',
      );
    }
  }

  /// AI 질문 생성이 안 될 때 기본 질문 은행으로 바로 시작한다.
  void startWithQuestionBank(SessionInput input) {
    _style = input.style;
    _input = input;
    state = state.copyWith(
      phase: InterviewPhase.inProgress,
      questions: QuestionBank.pick(input.type, input.questionCount),
      currentIndex: 0,
      userAnswers: const {},
      answerDurations: const {},
      elapsedSeconds: 0,
      questionStartedAt: 0,
      fromQuestionBank: true,
    );
  }

  /// 생성된 질문 중 하나만 골라 집중 연습 (질문 목록 화면의 "연습하기").
  /// 꼬리 질문은 그대로 이어지므로 짧은 세션이 된다.
  void practiceSingle(int index) {
    if (index < 0 || index >= state.questions.length) return;
    state = state.copyWith(
      phase: InterviewPhase.inProgress,
      questions: [state.questions[index]],
      currentIndex: 0,
      userAnswers: const {},
      answerDurations: const {},
      elapsedSeconds: 0,
      questionStartedAt: 0,
    );
  }

  void submitAnswer(String answer) {
    final q = state.currentQuestion;
    if (q == null) return;
    final updated = Map<String, String>.from(state.userAnswers);
    updated[q.id] = answer;
    final durations = Map<String, int>.from(state.answerDurations);
    durations[q.id] = state.currentQuestionSeconds;
    state = state.copyWith(userAnswers: updated, answerDurations: durations);
  }

  Future<void> nextQuestion(String answer) async {
    submitAnswer(answer);
    final q = state.currentQuestion!;

    if (answer.isNotEmpty && _followUpDepth(q) < 2) {
      try {
        final followUp = await _api.generateFollowUp(
          question: q,
          userAnswer: answer,
          style: _style,
        );
        if (followUp != null) {
          final updated = List<InterviewQuestion>.from(state.questions);
          updated.insert(state.currentIndex + 1, followUp);
          state = state.copyWith(
            questions: updated,
            currentIndex: state.currentIndex + 1,
            questionStartedAt: state.elapsedSeconds,
            phase: InterviewPhase.inProgress,
          );
          _persist();
          return;
        }
      } on Exception {
        // 꼬리 질문 실패 시 다음 기본 질문으로 진행
      }
    }

    if (state.isLastQuestion) {
      finish();
    } else {
      state = state.copyWith(
        currentIndex: state.currentIndex + 1,
        questionStartedAt: state.elapsedSeconds,
      );
      _persist();
    }
  }

  void _persist() {
    final input = _input;
    if (input == null || _snapshots == null) return;
    _snapshots.save(InterviewSnapshot(
      input: input,
      questions: state.questions,
      answers: state.userAnswers,
      durations: state.answerDurations,
      currentIndex: state.currentIndex,
      elapsedSeconds: state.elapsedSeconds,
      savedAt: DateTime.now(),
    ));
  }

  /// 저장 지점에서 면접을 되살린다.
  /// [forReport] 면 답을 제출한 질문까지만 남겨 바로 리포트를 만들 수 있게 끝난 상태로 둔다.
  void restore(InterviewSnapshot s, {required bool forReport}) {
    _input = s.input;
    _style = s.input.style;
    final questions = forReport ? s.submittedQuestions : s.questions;
    state = InterviewState(
      phase: forReport ? InterviewPhase.finished : InterviewPhase.inProgress,
      questions: questions,
      currentIndex: forReport ? 0 : s.currentIndex.clamp(0, questions.length - 1),
      userAnswers: s.answers,
      answerDurations: s.durations,
      elapsedSeconds: s.elapsedSeconds,
      questionStartedAt: s.elapsedSeconds,
    );
    if (forReport) _snapshots?.clear();
  }

  // 현재 질문의 꼬리질문 깊이 반환 (기본 질문=0, 1차 꼬리=1, 2차 꼬리=2)
  int _followUpDepth(InterviewQuestion q) {
    if (!q.isFollowUp) return 0;
    int depth = 1;
    String? parentId = q.parentQuestionId;
    while (parentId != null) {
      final parents = state.questions.where((x) => x.id == parentId).toList();
      if (parents.isEmpty) break;
      final parent = parents.first;
      if (!parent.isFollowUp) break;
      depth++;
      parentId = parent.parentQuestionId;
    }
    return depth;
  }

  void reset() => state = const InterviewState();

  void pause() => state = state.copyWith(phase: InterviewPhase.paused);
  void resume() => state = state.copyWith(phase: InterviewPhase.inProgress);

  void finish() {
    state = state.copyWith(phase: InterviewPhase.finished);
    _snapshots?.clear();
  }

  void tickTimer() {
    state = state.copyWith(
      timerSeconds: state.timerSeconds - 1,
      elapsedSeconds: state.elapsedSeconds + 1,
    );
  }

  void resetTimer(int seconds) =>
      state = state.copyWith(timerSeconds: seconds);
}
