import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/settings/settings_local_datasource.dart';

class AppSettings {
  /// 한 주에 목표로 하는 연습 세션 수 (홈 "주간 목표 진행도" 기준)
  final int weeklyGoal;

  /// 면접 중 시선 이탈 실시간 알림
  final bool gazeAlertEnabled;

  /// 면접관이 질문을 읽어주기 (TTS)
  final bool questionVoiceEnabled;

  const AppSettings({
    this.weeklyGoal = SettingsLocalDatasource.defaultWeeklyGoal,
    this.gazeAlertEnabled = true,
    this.questionVoiceEnabled = true,
  });

  AppSettings copyWith({
    int? weeklyGoal,
    bool? gazeAlertEnabled,
    bool? questionVoiceEnabled,
  }) =>
      AppSettings(
        weeklyGoal: weeklyGoal ?? this.weeklyGoal,
        gazeAlertEnabled: gazeAlertEnabled ?? this.gazeAlertEnabled,
        questionVoiceEnabled: questionVoiceEnabled ?? this.questionVoiceEnabled,
      );
}

final settingsLocalDatasourceProvider =
    Provider((_) => SettingsLocalDatasource());

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier(ref.read(settingsLocalDatasourceProvider));
});

/// 온보딩을 봤는지 — 앱 루트(AuthGate)가 온보딩/로그인 중 무엇을 보여줄지 정한다.
final onboardingSeenProvider =
    StateNotifierProvider<OnboardingSeenNotifier, bool>((ref) {
  return OnboardingSeenNotifier(ref.read(settingsLocalDatasourceProvider));
});

class OnboardingSeenNotifier extends StateNotifier<bool> {
  final SettingsLocalDatasource _ds;
  OnboardingSeenNotifier(this._ds) : super(_ds.onboardingSeen);

  void markSeen() {
    _ds.setOnboardingSeen(true);
    state = true;
  }
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  final SettingsLocalDatasource _ds;

  SettingsNotifier(this._ds)
      : super(AppSettings(
          weeklyGoal: _ds.weeklyGoal,
          gazeAlertEnabled: _ds.gazeAlertEnabled,
          questionVoiceEnabled: _ds.questionVoiceEnabled,
        ));

  static const weeklyGoalOptions = [2, 3, 5, 7];

  void setWeeklyGoal(int goal) {
    _ds.setWeeklyGoal(goal);
    state = state.copyWith(weeklyGoal: goal);
  }

  void setGazeAlertEnabled(bool enabled) {
    _ds.setGazeAlertEnabled(enabled);
    state = state.copyWith(gazeAlertEnabled: enabled);
  }

  void setQuestionVoiceEnabled(bool enabled) {
    _ds.setQuestionVoiceEnabled(enabled);
    state = state.copyWith(questionVoiceEnabled: enabled);
  }
}
