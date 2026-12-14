import '../data/local/settings/settings_local_datasource.dart';

/// 서버·API 키 없이 내 PC 에서 돌리는 실행 방식. 빌드할 때만 켤 수 있다:
///   flutter run -d chrome --dart-define=VVIEW_DEMO=true
///
/// - 로그인·회원가입은 이 PC 브라우저에만 저장하는 계정을 쓴다 (LocalAuthService, 서버 없음)
/// - AI 대신 기기 안의 예시 응답을 쓴다 (비용·외부 전송 없음, DemoApiService)
/// 일반 빌드에서는 false 로 컴파일되어 아무 영향이 없다.
const kDemoMode = bool.fromEnvironment('VVIEW_DEMO');

/// 실행하면 온보딩 없이 로그인·회원가입 화면부터 시작한다.
void prepareLocalRun() => SettingsLocalDatasource().setOnboardingSeen(true);
