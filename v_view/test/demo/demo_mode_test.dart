import 'dart:typed_data';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/data/local/history/history_local_datasource.dart';
import 'package:v_view/data/local/report/report_local_datasource.dart';
import 'package:v_view/demo/demo_api_service.dart';
import 'package:v_view/demo/demo_mode.dart';
import 'package:v_view/domain/gaze/gaze_metrics.dart';
import 'package:v_view/domain/interview/interview_question.dart';
import 'package:v_view/domain/session_setup/session_input.dart';

void main() {
  setUpAll(() async {
    dotenv.testLoad(fileInput: 'OPENAI_API_KEY=test');
    final empty = Uint8List(0);
    await Hive.openBox<Map>('history', bytes: empty);
    await Hive.openBox<Map>('reports', bytes: empty);
    await Hive.openBox('settings', bytes: empty);
  });

  test('일반 빌드에서는 데모 모드가 꺼져 있다', () {
    expect(kDemoMode, isFalse);
  });

  test('예시 기록은 비어 있을 때만 4개 넣고, 리포트에 질문별 평가가 있다', () {
    seedDemoData();
    seedDemoData(); // 두 번 불러도 늘지 않는다
    final items = HistoryLocalDatasource().loadAll();
    expect(items.length, 4);
    final report = ReportLocalDatasource().load(items.first.id)!;
    expect(report.qaList.first.evaluation, isNotNull);
    expect(Hive.box('settings').get('onboarding_seen'), isTrue);
  });

  test('예시 AI — 입력을 반영한 질문 수·꼬리 질문·평가', () async {
    final api = DemoApiService();
    const input = SessionInput(
      type: InterviewType.job,
      position: '데이터 분석가',
      company: '브이뷰',
      selfIntroduction: 's',
      questionCount: 5,
    );
    final qs = await api.generateQuestions(input);
    expect(qs.length, 5);
    expect(qs.first.text, contains('데이터 분석가'));

    final fu = await api.generateFollowUp(question: qs.first, userAnswer: '짧은 답');
    expect(fu?.isFollowUp, isTrue);
    expect(await api.generateFollowUp(question: qs[1], userAnswer: '짧은 답'), isNull);

    final fb = await api.generateFeedback(
      qaList: [
        QuestionAnswer(question: qs.first, userAnswer: '답변', answerDurationSeconds: 10),
        QuestionAnswer(question: qs[1], userAnswer: '', answerDurationSeconds: 0),
      ],
      gazeMetrics: GazeMetrics.empty,
    );
    expect(fb.improvements.length, 3);
    expect(fb.evaluations.first?.score, inInclusiveRange(40, 92));
    expect(fb.evaluations[1], isNull);
  });
}
