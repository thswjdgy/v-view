import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/config/app_config.dart';
import 'package:v_view/data/remote/ai/claude_api_service.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/state/interview/interview_provider.dart';

/// 저장소를 클론해 API 키 없이 실행한 경우 (테스트는 --dart-define 없이 돈다)
void main() {
  const input = SessionInput(
    type: InterviewType.job,
    position: '백엔드 개발자',
    company: '브이뷰',
    selfIntroduction: '자소서',
  );

  test('키를 넘기지 않으면 비어 있다', () {
    expect(AppConfig.hasOpenAiKey, isFalse);
  });

  test('키가 없으면 네트워크 요청 없이 바로 MissingApiKeyException', () async {
    await expectLater(
      ClaudeApiService().generateQuestions(input),
      throwsA(isA<MissingApiKeyException>()),
    );
  });

  test('질문 생성 화면에는 키가 없다는 안내가 뜨고, 기본 질문으로 이어갈 수 있다', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(interviewProvider.notifier).start(input);
    expect(c.read(interviewProvider).errorMessage, MissingApiKeyException.userMessage);

    c.read(interviewProvider.notifier).startWithQuestionBank(input);
    expect(c.read(interviewProvider).phase, InterviewPhase.inProgress);
  });
}
