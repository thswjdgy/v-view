enum InterviewType { job, personality, university }

/// 화면에 쓰는 면접 유형 이름 (모든 화면에서 같은 이름을 쓴다)
extension InterviewTypeLabel on InterviewType {
  String get label => switch (this) {
        InterviewType.job => '직무 면접',
        InterviewType.personality => '인성 면접',
        InterviewType.university => '대학 입시',
      };

  /// 필터 칩처럼 좁은 곳에 쓰는 짧은 이름
  String get shortLabel => switch (this) {
        InterviewType.job => '직무',
        InterviewType.personality => '인성',
        InterviewType.university => '대학 입시',
      };
}

/// 면접관 스타일 (InterviewAI 앱의 면접관 페르소나를 옮김).
/// 질문·꼬리 질문·피드백 프롬프트에 [prompt] 가 들어간다.
enum InterviewerStyle {
  standard('기본 면접관', '균형 잡힌 평가', '질문 의도에 맞게 균형 있게 묻고 평가해요.',
      '객관적이고 균형 잡힌 면접관입니다.'),
  executive('깐깐한 임원', '성과·근거 검증', '성과와 근거를 숫자로 끝까지 확인해요.',
      '성과와 결과를 집요하게 파고드는 깐깐한 임원 면접관입니다. 구체적인 수치와 근거를 강하게 요구하세요.'),
  practitioner('친근한 실무자', '실무 적합성 확인', '함께 일할 동료처럼 실제 업무 상황을 물어봐요.',
      '함께 일할 동료를 뽑는 친근한 실무자 면접관입니다. 실제 업무 상황에 얼마나 잘 맞는지에 집중하세요.'),
  pressure('압박 면접관', '논리 허점 추궁', '답변의 허점과 모호한 표현을 파고들어요.',
      '논리의 허점과 모호한 표현을 집요하게 추궁하는 압박 면접관입니다. 단호하고 직설적으로 질문하세요.');

  const InterviewerStyle(this.label, this.desc, this.guide, this.prompt);

  final String label;
  final String desc;

  /// 설정 화면에서 보여주는 한 줄 안내
  final String guide;

  /// AI 프롬프트에 넣는 면접관 설정
  final String prompt;
}

class SessionInput {
  final InterviewType type;
  final String position;
  final String company;
  final String selfIntroduction;
  final int questionCount;
  final int timerMinutes;
  final InterviewerStyle style;

  const SessionInput({
    required this.type,
    required this.position,
    required this.company,
    required this.selfIntroduction,
    this.questionCount = 3,
    this.timerMinutes = 2,
    this.style = InterviewerStyle.standard,
  });

  SessionInput copyWith({
    InterviewType? type,
    String? position,
    String? company,
    String? selfIntroduction,
    int? questionCount,
    int? timerMinutes,
    InterviewerStyle? style,
  }) {
    return SessionInput(
      type: type ?? this.type,
      position: position ?? this.position,
      company: company ?? this.company,
      selfIntroduction: selfIntroduction ?? this.selfIntroduction,
      questionCount: questionCount ?? this.questionCount,
      timerMinutes: timerMinutes ?? this.timerMinutes,
      style: style ?? this.style,
    );
  }
}
