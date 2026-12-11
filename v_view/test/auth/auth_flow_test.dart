import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/app.dart';
import 'package:v_view/data/local/hive_service.dart';
import 'package:v_view/data/remote/auth/auth_service.dart';
import 'package:v_view/data/remote/auth/firebase_service.dart';
import 'package:v_view/domain/auth/auth_validator.dart';
import 'package:v_view/domain/auth/user_model.dart';
import 'package:v_view/state/auth/auth_provider.dart';
import 'package:v_view/theme/app_theme.dart';
import 'package:v_view/ui/auth/login_screen.dart';
import 'package:v_view/ui/onboarding/onboarding_screen.dart';
import 'package:v_view/ui/shell/main_shell.dart';

import '../helpers/finders.dart';

final _user = UserModel(
  uid: 'qa',
  email: 'qa@example.com',
  name: 'QA',
  createdAt: DateTime(2026, 12, 1),
);

/// 계정별 저장소 전환을 디스크 없이 기록만 한다
class _FakeAccountStorage extends AccountStorage {
  final opened = <String>[];
  @override
  Future<void> use(String uid) async => opened.add(uid);
}

/// Firebase 없이 쓰는 가짜 인증 서비스 — 이 테스트에서는 서버 요청이 일어나면 안 된다.
class _FakeAuthService extends Fake implements AuthService {}

void main() {
  group('입력 검증', () {
    test('로그인 — 빈 값·잘못된 이메일을 서버에 보내기 전에 거른다', () {
      expect(AuthValidator.login('', 'pw'), '이메일을 입력해 주세요.');
      expect(AuthValidator.login('abc', 'pw'), '올바른 이메일 주소를 입력해 주세요.');
      expect(AuthValidator.login('a@b.co', ''), '비밀번호를 입력해 주세요.');
      expect(AuthValidator.login(' a@b.co ', 'pw'), isNull);
    });

    test('회원가입', () {
      String? v(String n, String e, String p, String c) =>
          AuthValidator.signup(name: n, email: e, password: p, passwordConfirm: c);
      expect(v('', 'a@b.co', '123456', '123456'), '이름을 입력해 주세요.');
      expect(v('QA', 'a@b', '123456', '123456'), '올바른 이메일 주소를 입력해 주세요.');
      expect(v('QA', 'a@b.co', '12345', '12345'), '비밀번호는 6자 이상이어야 해요.');
      expect(v('QA', 'a@b.co', '123456', '1234567'), '비밀번호가 일치하지 않아요.');
      expect(v('QA', 'a@b.co', '123456', '123456'), isNull);
    });
  });

  group('오류 문구 변환', () {
    test('Android 빈 값 오류(channel-error)를 알아들을 수 있는 말로', () {
      expect(
        FirebaseService.handleFirebaseError(FirebaseAuthException(code: 'channel-error')),
        '이메일과 비밀번호를 모두 입력해 주세요.',
      );
    });

    test('잘못된 계정 정보', () {
      expect(
        FirebaseService.handleFirebaseError(FirebaseAuthException(code: 'invalid-credential')),
        '이메일 또는 비밀번호가 올바르지 않습니다.',
      );
    });

    test('Firestore 오류·타임아웃도 원인을 알려준다', () {
      expect(
        FirebaseService.handleFirebaseError(
            FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')),
        '네트워크 연결을 확인해주세요.',
      );
      expect(
        FirebaseService.handleFirebaseError(
            FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')),
        contains('permission-denied'),
      );
      expect(
        FirebaseService.handleFirebaseError(TimeoutException('t')),
        contains('서버 응답'),
      );
    });
  });

  group('앱 루트 화면 전환 (AuthGate)', () {
    setUpAll(() async {
      final empty = Uint8List(0);
      await Future.wait([
        Hive.openBox<Map>('sessions', bytes: empty),
        Hive.openBox<Map>('reports', bytes: empty),
        Hive.openBox<Map>('history', bytes: empty),
        Hive.openBox<Map>('session_input', bytes: empty),
        Hive.openBox('settings', bytes: empty),
      ]);
    });

    testWidgets('온보딩 → 로그인 → (로그인) 메인 → (로그아웃) 로그인', (tester) async {
      Hive.box('settings').put('onboarding_seen', false);
      final auth = StreamController<UserModel?>();
      addTearDown(auth.close);
      final storage = _FakeAccountStorage();

      await tester.pumpWidget(ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(_FakeAuthService()),
          authStateProvider.overrideWith((ref) => auth.stream),
          accountStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AuthGate()),
      ));
      auth.add(null);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(OnboardingScreen), findsOneWidget);

      // 온보딩 건너뛰기 → 로그인 화면
      await tester.tap(findText('건너뛰기'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(Hive.box('settings').get('onboarding_seen'), isTrue);

      // 로그인 성공 → 그 계정의 기록 저장소를 연 뒤 메인
      auth.add(_user);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(); // 저장소를 연 뒤 메인을 그린다
      expect(find.byType(MainShell), findsOneWidget);
      expect(storage.opened, ['qa']);
      expect(find.byType(LoginScreen), findsNothing);

      // 로그아웃 → 다시 로그인 화면 (예전에는 메인에 그대로 남았다)
      auth.add(null);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
    });

    testWidgets('로그인 — 빈 칸이면 서버 요청 없이 안내 문구', (tester) async {
      Hive.box('settings').put('onboarding_seen', true);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(_FakeAuthService()),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AuthGate()),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(findText('로그인'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(findText('이메일을 입력해 주세요.'), findsOneWidget);
    });

    testWidgets('비밀번호 찾기 — 빈 이메일은 보내지 않고 안내', (tester) async {
      Hive.box('settings').put('onboarding_seen', true);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(_FakeAuthService()),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const AuthGate()),
      ));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(findText('비밀번호를 잊으셨나요?'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(findText('비밀번호 찾기'), findsOneWidget);
      await tester.tap(findText('메일 보내기'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(findText('이메일을 입력해 주세요.'), findsOneWidget);
    });
  });
}
