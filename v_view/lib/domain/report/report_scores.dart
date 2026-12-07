import '../gaze/gaze_metrics.dart';
import 'session_report.dart';

/// 리포트 화면의 점수 계산 (순수 함수).
///
/// - 시선 집중도 : 화면 응시율 그대로
/// - 답변 안정감 : AI 질문별 점수가 있으면 그 평균(답하지 않은 질문은 0점),
///                 없으면 답변을 남긴 질문 비율
/// - 표현력      : 답변 평균 글자 수(공백 제외, 200자 ≈ 1분 = 100점, 최소 20 / 최대 98)
///                 한국어는 조사가 붙어 띄어쓰기 단어 수가 적게 잡히므로 글자 수로 잰다
/// - 총점        : 0.4 × 시선 + 0.4 × 답변 + 0.2 × 표현력
///                 시선을 측정하지 못했으면(측정 불가) 시선을 빼고 답변 2 : 표현력 1 로 계산한다
///                 — 카메라가 없다고 0점 처리해 총점을 깎지 않기 위해
class ReportScores {
  final double gaze;
  final double answer;
  final double expression;

  /// 시선을 측정했는지 (측정 불가면 false)
  final bool gazeMeasured;

  const ReportScores({
    required this.gaze,
    required this.answer,
    required this.expression,
    this.gazeMeasured = true,
  });

  factory ReportScores.from(SessionReport report) {
    final answered = report.qaList
        .where((qa) => qa.userAnswer.trim().isNotEmpty)
        .toList();

    final evaluated = answered.every((qa) => qa.evaluation != null);
    final double answerScore;
    if (report.qaList.isEmpty) {
      answerScore = 0;
    } else if (answered.isNotEmpty && evaluated) {
      final sum = answered.map((qa) => qa.evaluation!.score).reduce((a, b) => a + b);
      answerScore = (sum / report.qaList.length).clamp(0.0, 100.0);
    } else {
      answerScore = (answered.length / report.qaList.length * 100).clamp(0.0, 100.0);
    }

    double expressionScore = 0;
    if (answered.isNotEmpty) {
      final avgChars = answered
              .map((qa) => qa.userAnswer.replaceAll(RegExp(r'\s+'), '').length)
              .reduce((a, b) => a + b) /
          answered.length;
      expressionScore = (avgChars / 200 * 100).clamp(20.0, 98.0);
    }

    return ReportScores(
      gaze: report.gazeMetrics.gazeRate.clamp(0.0, 100.0),
      answer: answerScore,
      expression: expressionScore,
      gazeMeasured: report.gazeMetrics.quality != GazeQuality.unavailable,
    );
  }

  double get total => (gazeMeasured
          ? gaze * 0.4 + answer * 0.4 + expression * 0.2
          : (answer * 0.4 + expression * 0.2) / 0.6)
      .clamp(0.0, 100.0);

  int get totalRounded => total.round();

  String get emoji => totalRounded >= 80
      ? '🎉'
      : totalRounded >= 60
          ? '💪'
          : '📝';

  String get message => totalRounded >= 80
      ? '수고하셨습니다! 훌륭한 답변이었어요.'
      : totalRounded >= 60
          ? '좋은 시작이에요! 계속 연습하면 더 좋아질 거예요.'
          : '꾸준한 연습이 실력 향상의 지름길이에요.';

  String get strengthText {
    final goodGaze = gazeMeasured && gaze >= 80;
    if (goodGaze && answer >= 80) {
      return '시선 집중도와 답변 완성도 모두 우수해요! 면접관에게 자신감 있는 모습을 보여줄 수 있을 거예요.';
    } else if (goodGaze) {
      return '시선 처리가 매우 자연스러웠어요. 카메라를 바라보는 습관이 잘 잡혀 있습니다!';
    } else if (answer >= 80) {
      return '대부분의 질문에 성실하게 답변하셨어요. 질문에 대한 준비가 잘 되어 있습니다!';
    }
    return '면접 연습을 완료하셨어요! 꾸준한 연습이 실력 향상의 지름길입니다.';
  }

  String improvementText(SessionReport report) {
    if (report.improvementPoints.isNotEmpty) {
      final p = report.improvementPoints.first;
      return '${p.title}: ${p.description}';
    }
    if (gazeMeasured && gaze < 60) {
      return '카메라를 더 자주 바라보는 연습이 필요해요. 시선이 분산되면 면접관에게 자신감이 없어 보일 수 있어요.';
    }
    return '답변할 때 STAR 기법(상황→과제→행동→결과)을 활용하면 더 구조적인 답변을 할 수 있어요.';
  }
}
