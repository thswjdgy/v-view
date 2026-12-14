import '../hive_service.dart';

/// 앱 설정 (Hive settings Box). 온보딩 노출 여부, 주간 목표 등 가벼운 키-값.
class SettingsLocalDatasource {
  static const _keyWeeklyGoal = 'weekly_goal';
  static const _keyOnboardingSeen = 'onboarding_seen';
  static const _keyGazeAlert = 'gaze_alert';
  static const _keyQuestionVoice = 'question_voice';

  static const defaultWeeklyGoal = 3;

  int get weeklyGoal =>
      HiveService.settingsBox.get(_keyWeeklyGoal, defaultValue: defaultWeeklyGoal)
          as int;

  void setWeeklyGoal(int value) =>
      HiveService.settingsBox.put(_keyWeeklyGoal, value);

  bool get onboardingSeen =>
      HiveService.settingsBox.get(_keyOnboardingSeen, defaultValue: false) as bool;

  void setOnboardingSeen(bool value) =>
      HiveService.settingsBox.put(_keyOnboardingSeen, value);

  /// 면접 중 시선 이탈 실시간 알림(안내 + 진동). 기본 켜짐.
  bool get gazeAlertEnabled =>
      HiveService.settingsBox.get(_keyGazeAlert, defaultValue: true) as bool;

  void setGazeAlertEnabled(bool value) =>
      HiveService.settingsBox.put(_keyGazeAlert, value);

  /// 면접관이 질문을 소리 내어 읽어주기(TTS). 기본 켜짐.
  bool get questionVoiceEnabled =>
      HiveService.settingsBox.get(_keyQuestionVoice, defaultValue: true) as bool;

  void setQuestionVoiceEnabled(bool value) =>
      HiveService.settingsBox.put(_keyQuestionVoice, value);
}
