import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v_view/data/local/history/history_local_datasource.dart';
import 'package:v_view/domain/history/session_history.dart';
import 'package:v_view/domain/session_setup/session_input.dart';
import 'package:v_view/state/auth/auth_provider.dart';
import 'package:v_view/state/session_setup/session_setup_provider.dart';
import 'package:v_view/theme/app_theme.dart';
import 'package:v_view/ui/history/history_list_screen.dart';
import 'package:v_view/ui/home/home_screen.dart';
import 'package:v_view/ui/profile/profile_screen.dart';
import 'package:v_view/ui/session_setup/session_confirm_screen.dart';
import 'package:v_view/ui/session_setup/session_setup_screen.dart';
import 'package:v_view/ui/shell/main_shell.dart';

import '../helpers/finders.dart';

/// 메인 탭·세션 설정 화면을 작은 폰(320×568) + 최대 글꼴 배율(1.3)로 그려
/// 글씨가 넘치지 않는지 확인한다. Hive 는 임시 폴더로, 로그인은 비로그인 상태로 대체.
const _smallPhone = Size(320, 568);
const _maxTextScale = 1.3;

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = _smallPhone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      authStateProvider.overrideWith((ref) => Stream.value(null)),
      ...overrides,
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(_maxTextScale)),
        child: c!,
      ),
      home: screen,
    ),
  ));
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  setUpAll(() async {
    // 파일을 쓰지 않는 메모리 전용 상자 (테스트의 가짜 시간 구역에서 IO 대기로 멈추지 않게)
    final empty = Uint8List(0);
    await Future.wait([
      Hive.openBox<Map>('sessions', bytes: empty),
      Hive.openBox<Map>('reports', bytes: empty),
      Hive.openBox<Map>('history', bytes: empty),
      Hive.openBox<Map>('session_input', bytes: empty),
      Hive.openBox('settings', bytes: empty),
    ]);
  });

  void seedHistory() {
    final ds = HistoryLocalDatasource();
    for (var i = 0; i < 4; i++) {
      ds.save(SessionHistoryItem(
        id: 'h$i',
        createdAt: DateTime.now().subtract(Duration(days: i)),
        interviewType: InterviewType.values[i % 3],
        position: '프론트엔드 및 모바일 애플리케이션 개발자',
        company: '아주 긴 이름을 가진 주식회사 브이뷰',
        gazeRate: 60.0 + i * 10,
        distractionCount: i,
        totalQuestions: 7,
        totalDurationSeconds: 600 + i * 60,
      ));
    }
  }

  testWidgets('홈 — 기록 없음', (tester) async {
    await _pump(
      tester,
      HomeScreen(onStartPractice: () {}, onViewAllHistory: () {}, onOpenProfile: () {}),
    );
    expect(findText('주간 목표 진행도'), findsOneWidget);
    // 기록이 없으면 큰 "—" 대신 안내, "전체보기" 는 숨긴다
    expect(findTextContaining('첫 연습을 마치면'), findsOneWidget);
    expect(findText('전체보기'), findsNothing);
  });

  testWidgets('기록·마이 — 기록이 없을 때 바로 시작 버튼과 알맞은 안내', (tester) async {
    await _pump(tester, const HistoryListScreen());
    expect(findText('첫 면접 시작하기'), findsOneWidget);

    await _pump(tester, const ProfileScreen());
    await tester.scrollUntilVisible(findText('삭제할 기록이 없어요'), 200);
    expect(findText('삭제할 기록이 없어요'), findsOneWidget);
    expect(findText('로그아웃'), findsOneWidget); // 데모 모드가 아니면 로그아웃 버튼
  });

  testWidgets('홈·기록·마이 — 기록이 있을 때', (tester) async {
    seedHistory();
    addTearDown(() => HistoryLocalDatasource().deleteAll());
    await _pump(
      tester,
      HomeScreen(onStartPractice: () {}, onViewAllHistory: () {}, onOpenProfile: () {}),
    );
    expect(findText('최근 연습 기록'), findsOneWidget);

    await _pump(tester, const HistoryListScreen());
    expect(findText('최근 시선 지표 추이'), findsOneWidget);

    await _pump(tester, const ProfileScreen());
    expect(findText('주간 목표'), findsOneWidget);
    expect(findText('시선 이탈 알림'), findsOneWidget);
  });

  testWidgets('탭을 바꾸면 그 탭은 맨 위부터 보인다', (tester) async {
    seedHistory();
    addTearDown(() => HistoryLocalDatasource().deleteAll());
    await _pump(tester, const MainShell());

    double homeOffset() => tester
        .state<ScrollableState>(find.descendant(
            of: find.byType(HomeScreen), matching: find.byType(Scrollable)).first)
        .position
        .pixels;

    await tester.drag(find.byType(HomeScreen), const Offset(0, -400));
    await tester.pump(const Duration(seconds: 1));
    expect(homeOffset(), greaterThan(0));

    await tester.tap(findText('기록'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(findText('홈'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(homeOffset(), 0);
  });

  testWidgets('세션 설정 — 비활성 버튼 안내 문구가 보인다', (tester) async {
    await _pump(tester, const SessionSetupScreen());
    expect(findTextContaining('입력이 필요해요'), findsOneWidget);
    expect(findTextContaining('직무 역량'), findsOneWidget);

    // 유형을 바꾸면 안내도 바뀐다
    await tester.ensureVisible(findText('대학 입시'));
    await tester.pump();
    await tester.tap(findText('대학 입시'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(findTextContaining('전공 적합성'), findsOneWidget);

    // 면접관 스타일 선택과 직무(전공) 추천
    expect(findText('면접관 스타일'), findsOneWidget);
    final field = find.widgetWithText(TextFormField, '예) 컴퓨터공학과');
    await tester.ensureVisible(field);
    await tester.enterText(field, '컴퓨터');
    await tester.pump(const Duration(milliseconds: 300));
    expect(findText('컴퓨터공학과'), findsOneWidget);
    await tester.ensureVisible(findText('컴퓨터공학과'));
    await tester.pump();
    await tester.tap(findText('컴퓨터공학과'));
    await tester.pump(const Duration(milliseconds: 300));
    // 추천을 고르면 입력칸이 채워지고, 정확히 일치하므로 추천 칩은 사라진다
    final editable = tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)));
    expect(editable.controller.text, '컴퓨터공학과');
    expect(find.byIcon(Icons.add_rounded), findsNothing);
  });

  testWidgets('세션 확인 — 긴 입력값', (tester) async {
    await _pump(
      tester,
      const SessionConfirmScreen(),
      overrides: [
        sessionInputProvider.overrideWith((ref) => SessionInputNotifier(const SessionInput(
              type: InterviewType.university,
              position: '컴퓨터공학과 인공지능 융합 전공',
              company: '한국과학기술원 대학원 진학 면접',
              selfIntroduction: '저는 고등학교 시절부터 로봇 동아리에서 활동하며 센서 데이터를 다루는 프로그램을 만들어 왔습니다. '
                  '대학에서는 머신러닝 수업을 들으며 실제 데이터를 정제하고 모델을 학습시키는 과정에 흥미를 느꼈습니다.',
              questionCount: 7,
              timerMinutes: 3,
            ))),
      ],
    );
    expect(findText('세션 정보'), findsOneWidget);
  });
}
