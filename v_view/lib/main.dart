import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/local/auth/local_auth_service.dart';
import 'data/local/hive_service.dart';
import 'demo/demo_api_service.dart';
import 'demo/demo_mode.dart';
import 'state/interview/interview_provider.dart';
import 'firebase_options.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HiveService.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kDemoMode) {
    // 로컬 모드: 체험 계정을 만들고 그 계정에만 예시 기록을 넣는다 (새로 가입한 계정은 빈 기록으로 시작)
    await HiveService.useAccount(LocalAuthService.ensureSampleAccount());
    seedDemoData();
  }
  runApp(ProviderScope(
    // 데모 모드: AI 대신 예시 응답 (lib/demo/demo_mode.dart)
    overrides: [
      if (kDemoMode) claudeApiServiceProvider.overrideWithValue(DemoApiService()),
    ],
    child: const VViewApp(),
  ));
}
