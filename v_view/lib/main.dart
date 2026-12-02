import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/local/hive_service.dart';
import 'demo/demo_api_service.dart';
import 'demo/demo_mode.dart';
import 'state/interview/interview_provider.dart';
import 'firebase_options.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await HiveService.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (kDemoMode) seedDemoData();
  runApp(ProviderScope(
    // 데모 모드: AI 대신 예시 응답 (lib/demo/demo_mode.dart)
    overrides: [
      if (kDemoMode) claudeApiServiceProvider.overrideWithValue(DemoApiService()),
    ],
    child: const VViewApp(),
  ));
}
