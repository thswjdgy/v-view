/// 빌드·실행 시 `--dart-define` 으로 넘기는 설정값.
///
/// API 키는 코드나 저장소에 두지 않는다. `.env` 파일을 만들어 실행 옵션으로 넘긴다:
///   flutter run --dart-define-from-file=.env
/// 키 없이 실행해도 앱은 동작하고, AI 기능은 기본 질문 은행·시선 지표 리포트로 대신한다.
abstract final class AppConfig {
  /// OpenAI API 키 (.env 의 OPENAI_API_KEY)
  static const openAiApiKey = String.fromEnvironment('OPENAI_API_KEY');

  static bool get hasOpenAiKey => openAiApiKey.trim().isNotEmpty;
}

/// API 키 없이 AI 기능을 부르면 던진다 — 화면은 기본 질문/최소 리포트로 대신한다.
class MissingApiKeyException implements Exception {
  const MissingApiKeyException();

  static const userMessage =
      'OpenAI API 키가 설정되지 않아 AI 맞춤 질문을 만들 수 없어요. 기본 질문으로 연습할 수 있어요.';

  @override
  String toString() => 'MissingApiKeyException: OPENAI_API_KEY 가 비어 있음';
}
