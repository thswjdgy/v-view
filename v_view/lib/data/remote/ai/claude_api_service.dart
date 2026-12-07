import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import '../../../config/app_config.dart';
import '../../../domain/session_setup/session_input.dart';
import '../../../domain/interview/interview_question.dart';
import '../../../domain/report/session_report.dart';
import '../../../domain/gaze/gaze_metrics.dart';

// OpenAI API 기반 AI 서비스 (gpt-4o-mini)
class ClaudeApiService {
  static const _baseUrl = 'https://api.openai.com/v1';
  static const _model = 'gpt-4o-mini';
  static const _timeoutSeconds = 30;

  late final Dio _dio;

  ClaudeApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: _timeoutSeconds),
      receiveTimeout: const Duration(seconds: _timeoutSeconds),
      headers: {
        'Authorization': 'Bearer ${AppConfig.openAiApiKey}',
        'Content-Type': 'application/json',
      },
    ));
    // 재시도가 먼저 — 그래도 실패하면 사용자용 메시지로 바꾼다.
    _dio.interceptors
      ..add(_RetryInterceptor(_dio))
      ..add(_NetworkErrorInterceptor());
  }

  /// 키가 없으면 네트워크를 타지 않고 바로 알린다 (401 을 기다리지 않게)
  void _requireKey() {
    if (!AppConfig.hasOpenAiKey) throw const MissingApiKeyException();
  }

  static const _jsonSystem =
      '반드시 유효한 JSON만 반환하세요. 설명이나 마크다운 코드블록을 포함하지 마세요.';

  Future<List<InterviewQuestion>> generateQuestions(SessionInput input) async {
    _requireKey();
    final response = await _dio.post('/chat/completions', data: {
      'model': _model,
      'messages': [
        {'role': 'system', 'content': _jsonSystem},
        {'role': 'user', 'content': _buildQuestionPrompt(input)},
      ],
    });
    return _parseQuestions(response.data);
  }

  /// 꼬리질문이 필요하면 반환, 불필요하면 null 반환
  Future<InterviewQuestion?> generateFollowUp({
    required InterviewQuestion question,
    required String userAnswer,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async {
    _requireKey();
    final response = await _dio.post('/chat/completions', data: {
      'model': _model,
      'messages': [
        {'role': 'system', 'content': _jsonSystem},
        {'role': 'user', 'content': _buildFollowUpPrompt(question, userAnswer, style)},
      ],
    });
    return _parseFollowUp(response.data, question.id);
  }

  /// 개선 포인트 TOP3 와 질문별 요약·평가(점수·잘한 점·아쉬운 점·모범 답변)를 함께 받는다.
  Future<AiFeedback> generateFeedback({
    required List<QuestionAnswer> qaList,
    required GazeMetrics gazeMetrics,
    InterviewerStyle style = InterviewerStyle.standard,
  }) async {
    _requireKey();
    final response = await _dio.post('/chat/completions', data: {
      'model': _model,
      'messages': [
        {'role': 'system', 'content': _jsonSystem},
        {'role': 'user', 'content': _buildFeedbackPrompt(qaList, gazeMetrics, style)},
      ],
    });
    return parseFeedbackContent(_extractContent(response.data), qaList.length);
  }

  String _buildQuestionPrompt(SessionInput input) {
    final typeName = switch (input.type) {
      InterviewType.job => '직무면접',
      InterviewType.personality => '인성면접',
      InterviewType.university => '대학입시면접',
    };
    return '''당신은 "${input.style.label}" 성향의 면접관입니다. ${input.style.prompt}
아래 정보를 바탕으로 $typeName 예상 질문 ${input.questionCount}개를 JSON 배열로 생성하세요.
직종/전공: ${input.position}
회사/학교: ${input.company}
자기소개서: ${input.selfIntroduction}

응답 형식 (JSON만 반환):
[{"id":"q1","text":"질문 내용","intent":"평가 포인트"},...]''';
  }

  String _buildFollowUpPrompt(
      InterviewQuestion q, String answer, InterviewerStyle style) {
    return '''당신은 "${style.label}" 성향의 면접관입니다. ${style.prompt}

면접 질문: ${q.text}
지원자 답변: $answer

위 답변을 분석하여 꼬리 질문이 필요한지 판단하세요.

꼬리 질문이 필요한 경우 (모두 해당 시):
- 답변이 모호하거나 두루뭉술한 경우
- 구체적인 사례나 근거가 없는 경우
- 질문의 핵심을 회피하거나 벗어난 경우
- 언급한 내용에 대해 추가 설명이 필요한 경우

꼬리 질문이 불필요한 경우 (하나라도 해당 시):
- 답변이 구체적이고 완결성이 있는 경우
- 이미 충분한 근거와 사례를 포함한 경우
- 단순 확인 질문에 명확히 답한 경우

필요한 경우: {"needsFollowUp":true,"text":"꼬리 질문 내용","intent":"평가 포인트"}
불필요한 경우: {"needsFollowUp":false}''';
  }

  String _buildFeedbackPrompt(
      List<QuestionAnswer> qaList, GazeMetrics gaze, InterviewerStyle style) {
    final qaText = qaList
        .asMap()
        .entries
        .map((e) =>
            'Q${e.key + 1}. 질문: ${e.value.question.text}\n답변: ${e.value.userAnswer.trim().isEmpty ? '(답변 없음)' : e.value.userAnswer}')
        .join('\n\n');
    return '''당신은 채용 컨설팅 전문가이자 "${style.label}" 성향의 면접관입니다. ${style.prompt}
아래 면접 세션을 분석해 객관적이고 건설적인 피드백을 작성하세요.
답변 평가 기준: 논리성(STAR: 상황·과제·행동·결과), 질문 의도 적합성, 구체성(수치·사례).

[Q&A]
$qaText

[시선 지표]
화면 응시율: ${gaze.gazeRate.toStringAsFixed(1)}%
시선 분산 횟수: ${gaze.distractionCount}회
시선 분산 총 시간: ${gaze.totalDistractionSeconds.toStringAsFixed(1)}초
최장 분산 시간: ${gaze.maxDistractionSeconds.toStringAsFixed(1)}초
측정 품질: ${gaze.quality.name}${gaze.quality == GazeQuality.unavailable ? ' (시선을 측정하지 못함 — 위 시선 수치는 무시하고 시선 관련 지적은 하지 말 것)' : ''}

아래 형식의 JSON 객체 하나만 반환하세요.
- improvements: 개선 포인트 TOP3 (각 항목에 근거 지표 1개 이상)
- questions: Q1부터 순서대로 ${qaList.length}개. 답변이 없으면 null. 각 항목은
  summary(답변 핵심 1~2문장), score(0~100 정수), good(잘한 점 1~2문장), improve(아쉬운 점 1~2문장),
  better(지원자의 경험을 살려 STAR 구조로 다듬은 모범 답변 3~5문장)
형식: {"improvements":[{"title":"개선항목","description":"상세설명","evidenceMetric":"근거지표"}],"questions":[{"summary":"","score":75,"good":"","improve":"","better":""},null]}''';
  }

  // OpenAI 응답: choices[0].message.content
  String _extractContent(Map<String, dynamic> data) =>
      data['choices'][0]['message']['content'] as String;

  List<InterviewQuestion> _parseQuestions(Map<String, dynamic> data) {
    final text = _extractContent(data);
    final list = (_extractJson(text) as List).cast<Map<String, dynamic>>();
    return list
        .map((q) => InterviewQuestion(
              id: q['id'] as String,
              text: q['text'] as String,
              intent: q['intent'] as String,
            ))
        .toList();
  }

  InterviewQuestion? _parseFollowUp(Map<String, dynamic> data, String parentId) {
    final text = _extractContent(data);
    final q = _extractJson(text) as Map<String, dynamic>;
    if (q['needsFollowUp'] == false) return null;
    return InterviewQuestion(
      id: 'fu_${DateTime.now().millisecondsSinceEpoch}',
      text: q['text'] as String,
      intent: q['intent'] as String,
      isFollowUp: true,
      parentQuestionId: parentId,
    );
  }

  /// 피드백 응답 본문 파싱. 예전 형식(개선 포인트 배열만, summaries 배열)도 받는다.
  /// 질문별 결과는 [qaCount] 길이로 맞추고 빈 값은 null 로 본다.
  @visibleForTesting
  static AiFeedback parseFeedbackContent(String text, int qaCount) {
    final decoded = _extractJson(text);
    final List rawPoints;
    List rawSummaries = const [];
    List rawQuestions = const [];
    if (decoded is List) {
      rawPoints = decoded;
    } else {
      final map = decoded as Map<String, dynamic>;
      rawPoints = (map['improvements'] as List?) ?? const [];
      rawSummaries = (map['summaries'] as List?) ?? const [];
      rawQuestions = (map['questions'] as List?) ?? const [];
    }
    String? clean(Object? v) {
      final s = v?.toString().trim() ?? '';
      return s.isEmpty || s == 'null' ? null : s;
    }

    Map? questionAt(int i) =>
        i < rawQuestions.length && rawQuestions[i] is Map ? rawQuestions[i] as Map : null;
    final improvements = rawPoints
        .cast<Map<String, dynamic>>()
        .map((p) => ImprovementPoint(
              title: p['title'] as String,
              description: p['description'] as String,
              evidenceMetric: p['evidenceMetric'] as String,
            ))
        .take(3)
        .toList();
    final summaries = List<String?>.generate(qaCount, (i) {
      final q = questionAt(i);
      if (q != null) return clean(q['summary']);
      return i < rawSummaries.length ? clean(rawSummaries[i]) : null;
    });
    final evaluations = List<AnswerEvaluation?>.generate(qaCount, (i) {
      final q = questionAt(i);
      final score = q?['score'];
      if (q == null || score is! num) return null;
      return AnswerEvaluation(
        score: score.round().clamp(0, 100),
        good: clean(q['good']) ?? '',
        improve: clean(q['improve']) ?? '',
        betterAnswer: clean(q['better']) ?? '',
      );
    });
    return AiFeedback(
      improvements: improvements,
      summaries: summaries,
      evaluations: evaluations,
    );
  }

  static dynamic _extractJson(String text) {
    final startBracket = text.indexOf('[');
    final startBrace = text.indexOf('{');
    final int start;
    final int end;
    if (startBracket != -1 && (startBrace == -1 || startBracket < startBrace)) {
      start = startBracket;
      end = text.lastIndexOf(']') + 1;
    } else {
      start = startBrace;
      end = text.lastIndexOf('}') + 1;
    }
    if (start == -1 || end <= start) throw const FormatException('No JSON found');
    return json.decode(text.substring(start, end));
  }
}

/// 연결 실패·서버 과부하(429/5xx)일 때 1초 뒤 한 번만 다시 보낸다.
/// 응답 지연(타임아웃)은 기다림이 두 배가 되므로 재시도하지 않는다.
@visibleForTesting
bool shouldRetryRequest(DioException err) {
  if (err.requestOptions.extra[_RetryInterceptor.retriedKey] == true) return false;
  if (err.type == DioExceptionType.connectionError) return true;
  final status = err.response?.statusCode;
  return err.type == DioExceptionType.badResponse &&
      status != null &&
      (status == 429 || status >= 500);
}

class _RetryInterceptor extends Interceptor {
  _RetryInterceptor(this._dio);
  final Dio _dio;

  static const retriedKey = 'vview_retried';

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (!shouldRetryRequest(err)) return handler.next(err);
    await Future<void>.delayed(const Duration(seconds: 1));
    final options = err.requestOptions..extra[retriedKey] = true;
    try {
      handler.resolve(await _dio.fetch(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}

class _NetworkErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final enriched = switch (err.type) {
      DioExceptionType.connectionError => err.copyWith(
          message: '인터넷 연결을 확인해주세요. (연결 오류)',
        ),
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout =>
        err.copyWith(
          message: 'AI 서버 응답이 지연되고 있습니다. ($_timeoutSeconds초 초과)',
        ),
      DioExceptionType.badResponse => err.copyWith(
          message: 'API 오류: ${err.response?.statusCode}',
        ),
      _ => err,
    };
    handler.next(enriched);
  }
}

const _timeoutSeconds = ClaudeApiService._timeoutSeconds;
