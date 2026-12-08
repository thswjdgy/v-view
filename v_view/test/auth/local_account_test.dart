import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/data/local/auth/local_auth_service.dart';
import 'package:v_view/data/local/history/history_local_datasource.dart';
import 'package:v_view/data/local/hive_service.dart';
import 'package:v_view/domain/history/session_history.dart';
import 'package:v_view/domain/session_setup/session_input.dart';

/// 로컬 모드 계정(이 PC 에만 저장)과 계정별 기록 분리.
/// 계정마다 Hive 상자를 새로 열어야 해서 임시 폴더에 실제 파일로 저장한다.
void main() {
  late Directory dir;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('vview_accounts');
    Hive.init(dir.path);
    await Future.wait([
      for (final name in ['sessions', 'reports', 'history', 'session_input', 'accounts'])
        Hive.openBox<Map>(name),
      Hive.openBox('settings'),
    ]);
  });

  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  SessionHistoryItem item(String id) => SessionHistoryItem(
        id: id,
        createdAt: DateTime(2026, 12, 1),
        interviewType: InterviewType.job,
        position: '마케터',
        company: '그린테이블',
        gazeRate: 80,
        distractionCount: 1,
        totalQuestions: 3,
        totalDurationSeconds: 120,
      );

  group('로컬 계정', () {
    test('가입하면 바로 로그인되고, 같은 이메일은 다시 가입할 수 없다', () async {
      final auth = LocalAuthService();
      final user = await auth.signUpWithEmail('Me@Example.com ', 'secret1', ' 손정효 ');
      expect(user.name, '손정효');
      expect(user.email, 'Me@Example.com');
      expect(await auth.authStateChanges.first, isNotNull);

      expect(
        () => auth.signUpWithEmail('me@example.com', 'other12', '다른 사람'),
        throwsA(predicate((e) => '$e'.contains('이미 가입된 이메일'))),
      );
    });

    test('비밀번호는 원문으로 저장하지 않는다', () {
      final raw = HiveService.accountsBox.get('me@example.com')!;
      expect(raw.values, isNot(contains('secret1')));
      expect(raw['hash'], isNotEmpty);
    });

    test('로그아웃 → 틀린 비밀번호는 거절, 맞으면 로그인 (이메일 대소문자 무시)', () async {
      final auth = LocalAuthService();
      await auth.signOut();
      expect(await auth.authStateChanges.first, isNull);

      expect(
        () => auth.signInWithEmail('me@example.com', 'wrong!'),
        throwsA(predicate((e) => '$e'.contains('올바르지 않습니다'))),
      );
      final user = await auth.signInWithEmail('ME@example.com', 'secret1');
      expect(user.name, '손정효');
    });

    test('이름을 바꾸면 로그인 상태에도 바로 반영된다', () async {
      final auth = LocalAuthService();
      final next = auth.authStateChanges.skip(1).first;
      await auth.updateName('정효');
      expect((await next)!.name, '정효');
    });

    test('회원 탈퇴는 비밀번호가 맞아야 하고, 탈퇴하면 로그인할 수 없다', () async {
      final auth = LocalAuthService();
      expect(() => auth.deleteAccount('wrong!'),
          throwsA(predicate((e) => '$e'.contains('비밀번호'))));
      await auth.deleteAccount('secret1');
      expect(await auth.authStateChanges.first, isNull);
      expect(() => auth.signInWithEmail('me@example.com', 'secret1'), throwsException);
    });

    test('체험 계정은 한 번만 만들어지고 정해진 비밀번호로 들어갈 수 있다', () async {
      expect(LocalAuthService.ensureSampleAccount(), LocalAuthService.sampleUid);
      expect(LocalAuthService.ensureSampleAccount(), LocalAuthService.sampleUid);
      final user = await LocalAuthService()
          .signInWithEmail(LocalAuthService.sampleEmail, LocalAuthService.samplePassword);
      expect(user.uid, LocalAuthService.sampleUid);
      await LocalAuthService().signOut();
    });
  });

  group('계정별 기록', () {
    test('계정마다 기록이 따로 보이고, 탈퇴하면 그 계정 기록만 지워진다', () async {
      final history = HistoryLocalDatasource();

      await HiveService.useAccount('local_a');
      history.save(item('a1'));
      await HiveService.useAccount('local_B'); // 대소문자가 섞인 uid 도 안전한 상자 이름으로
      expect(history.loadAll(), isEmpty);
      history.save(item('b1'));
      history.save(item('b2'));

      await HiveService.useAccount('local_a');
      expect(history.loadAll().map((e) => e.id), ['a1']);

      await HiveService.deleteAccountData('local_B');
      await HiveService.useAccount('local_B');
      expect(history.loadAll(), isEmpty);
    });

    test('예전 버전(계정 구분 없음)의 기록은 처음 로그인한 계정 하나만 이어받는다', () async {
      Hive.box<Map>('history').put('old', {'id': 'old'});

      await HiveService.useAccount('firebase_first', claimLegacy: true);
      expect(HiveService.historyBox.containsKey('old'), isTrue);

      await HiveService.useAccount('firebase_second', claimLegacy: true);
      expect(HiveService.historyBox.containsKey('old'), isFalse);
    });
  });
}
