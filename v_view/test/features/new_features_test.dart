import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/data/local/history/history_local_datasource.dart';
import 'package:v_view/data/remote/ai/claude_api_service.dart';
import 'package:v_view/data/remote/gaze/gaze_analyzer.dart' show GazeFrame;
import 'package:v_view/domain/history/session_history.dart';
import 'package:v_view/domain/interview/interview_question.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/state/gaze/gaze_provider.dart';
import 'package:v_view/state/report/report_provider.dart';
import 'package:v_view/ui/report/widgets/gaze_trend_chart.dart';

void main() {
  group('AI 피드백 응답 파싱 (개선 포인트 + 질문별 요약)', () {
    test('새 형식 — improvements 와 summaries 를 함께 읽는다', () {
      const text = '''{"improvements":[
        {"title":"A","description":"a","evidenceMetric":"응시율"},
        {"title":"B","description":"b","evidenceMetric":"분산"}],
        "summaries":["첫 답변 요약", null]}''';
      final fb = ClaudeApiService.parseFeedbackContent(text, 2);
      expect(fb.improvements.map((p) => p.title), ['A', 'B']);
      expect(fb.summaries, ['첫 답변 요약', null]);
    });

    test('예전 형식(배열만)도 받고 요약은 비어 있다', () {
      const text = '[{"title":"A","description":"a","evidenceMetric":"x"}]';
      final fb = ClaudeApiService.parseFeedbackContent(text, 2);
      expect(fb.improvements.length, 1);
      expect(fb.summaries, [null, null]);
    });

    test('요약 개수는 질문 수에 맞추고 빈 문자열은 null, 개선 포인트는 최대 3개', () {
      const text = '''코드블록 앞 설명 {"improvements":[
        {"title":"1","description":"","evidenceMetric":""},
        {"title":"2","description":"","evidenceMetric":""},
        {"title":"3","description":"","evidenceMetric":""},
        {"title":"4","description":"","evidenceMetric":""}],
        "summaries":["  ", "요약2", "요약3", "넘침"]}''';
      final fb = ClaudeApiService.parseFeedbackContent(text, 3);
      expect(fb.improvements.length, 3);
      expect(fb.summaries, [null, '요약2', '요약3']);
    });
  });

  group('네트워크 자동 재시도 조건', () {
    DioException err(DioExceptionType type, {int? status, bool retried = false}) {
      final opts = RequestOptions(path: '/x');
      if (retried) opts.extra['vview_retried'] = true;
      return DioException(
        requestOptions: opts,
        type: type,
        response: status == null ? null : Response(requestOptions: opts, statusCode: status),
      );
    }

    test('연결 실패·429·5xx 는 재시도', () {
      expect(shouldRetryRequest(err(DioExceptionType.connectionError)), isTrue);
      expect(shouldRetryRequest(err(DioExceptionType.badResponse, status: 429)), isTrue);
      expect(shouldRetryRequest(err(DioExceptionType.badResponse, status: 503)), isTrue);
    });

    test('4xx·타임아웃·이미 재시도한 요청은 재시도하지 않는다', () {
      expect(shouldRetryRequest(err(DioExceptionType.badResponse, status: 401)), isFalse);
      expect(shouldRetryRequest(err(DioExceptionType.receiveTimeout)), isFalse);
      expect(
        shouldRetryRequest(err(DioExceptionType.connectionError, retried: true)),
        isFalse,
      );
    });
  });

  test('Q&A 에 요약을 순서대로 붙이고 빈 답변에는 붙이지 않는다', () {
    const q = InterviewQuestion(id: 'q', text: '질문', intent: '의도');
    final qa = [
      const QuestionAnswer(question: q, userAnswer: '답변', answerDurationSeconds: 30),
      const QuestionAnswer(question: q, userAnswer: '  ', answerDurationSeconds: 5),
      const QuestionAnswer(question: q, userAnswer: '답변3', answerDurationSeconds: 10),
    ];
    final result = ReportNotifier.withAiResults(qa, ['요약1', '요약2']);
    expect(result.map((e) => e.aiSummary), ['요약1', null, null]);
    expect(result.first.answerDurationSeconds, 30);
  });

  group('시선 이탈 실시간 경고 판정', () {
    final t0 = DateTime(2026, 1, 1);
    GazeFrame f(int ms, {bool gazing = false, bool face = true}) => GazeFrame(
          isGazing: gazing,
          faceDetected: face,
          timestamp: t0.add(Duration(milliseconds: ms)),
        );

    late ProviderContainer c;
    late GazeNotifier n;
    GazeState st() => c.read(gazeProvider);
    setUp(() {
      c = ProviderContainer();
      addTearDown(c.dispose);
      n = c.read(gazeProvider.notifier)..start();
    });

    test('3초 이상 화면을 보지 않으면 경고 상태가 된다', () {
      n.addFrame(f(0));
      n.addFrame(f(2900));
      expect(st().isLongDistracted, isFalse);
      n.addFrame(f(3000));
      expect(st().isLongDistracted, isTrue);
    });

    test('다시 화면을 보면 경고가 풀리고 이탈 시간도 처음부터 잰다', () {
      n.addFrame(f(0));
      n.addFrame(f(3500));
      n.addFrame(f(3600, gazing: true));
      expect(st().isLongDistracted, isFalse);
      expect(st().distractedSince, isNull);
      n.addFrame(f(4000));
      n.addFrame(f(6000));
      expect(st().isLongDistracted, isFalse);
    });

    test('얼굴이 안 잡힌 프레임은 이탈로 보지 않는다', () {
      n.addFrame(f(0, face: false));
      n.addFrame(f(5000, face: false));
      expect(st().isLongDistracted, isFalse);
    });

    test('측정이 멈춘 뒤 들어온 프레임은 무시한다', () {
      n.stop();
      n.addFrame(f(0));
      expect(st().frames, isEmpty);
    });
  });

  group('추이 지표 표시', () {
    test('값·변화량 형식', () {
      expect(TrendMetric.gazeRate.format(84.6), '85%');
      expect(TrendMetric.gazeRate.formatDelta(5), '+5%p');
      expect(TrendMetric.distractionCount.formatDelta(-2), '-2회');
      expect(TrendMetric.distractionSeconds.format(4.25), '4.3초');
      expect(TrendMetric.distractionSeconds.formatDelta(0), '±0.0초');
    });

    test('응시율만 높을수록 좋다', () {
      expect(TrendMetric.gazeRate.higherIsBetter, isTrue);
      expect(TrendMetric.distractionCount.higherIsBetter, isFalse);
      expect(TrendMetric.distractionSeconds.higherIsBetter, isFalse);
    });
  });

  group('기록 저장 — 분산 시간 필드', () {
    setUpAll(() async {
      await Hive.openBox<Map>('history', bytes: Uint8List(0));
    });

    test('분산 시간이 저장되고 다시 읽힌다', () {
      final ds = HistoryLocalDatasource();
      ds.save(SessionHistoryItem(
        id: 'new',
        createdAt: DateTime(2026, 11, 24),
        interviewType: InterviewType.job,
        position: 'p',
        company: 'c',
        gazeRate: 80,
        distractionCount: 2,
        totalDistractionSeconds: 3.5,
        totalQuestions: 3,
        totalDurationSeconds: 300,
      ));
      expect(ds.loadAll().single.totalDistractionSeconds, 3.5);
      ds.deleteAll();
    });

    test('필드가 없던 예전 기록은 0 으로 읽힌다', () {
      Hive.box<Map>('history').put('old', {
        'id': 'old',
        'createdAt': DateTime(2026, 5, 1).toIso8601String(),
        'interviewType': 0,
        'position': 'p',
        'company': 'c',
        'gazeRate': 70.0,
        'distractionCount': 1,
        'totalQuestions': 3,
        'totalDurationSeconds': 200,
      });
      expect(HistoryLocalDatasource().loadAll().single.totalDistractionSeconds, 0);
    });
  });
}
