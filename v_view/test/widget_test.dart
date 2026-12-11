import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/theme/app_theme.dart';
import 'package:v_view/widgets/score_ring.dart';
import 'package:v_view/widgets/v_bot_mascot.dart';
import 'package:v_view/widgets/v_view_bottom_nav.dart';
import 'package:v_view/widgets/v_view_button.dart';
import 'package:v_view/widgets/v_view_card.dart';
import 'helpers/finders.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('VViewButton', () {
    testWidgets('탭하면 onPressed 가 호출된다', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(_wrap(
        VViewButton(label: '시작', onPressed: () => tapped++),
      ));
      await tester.tap(findText('시작'));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });

    testWidgets('onPressed 가 null 이면 탭해도 아무 일도 없다', (tester) async {
      await tester.pumpWidget(_wrap(
        const VViewButton(label: '비활성', onPressed: null),
      ));
      await tester.tap(findText('비활성'));
      await tester.pumpAndSettle();
      expect(findText('비활성'), findsOneWidget);
    });

    testWidgets('isLoading 이면 라벨 대신 스피너', (tester) async {
      await tester.pumpWidget(_wrap(
        VViewButton(label: '로딩', isLoading: true, onPressed: () {}),
      ));
      expect(findText('로딩'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('모든 variant 가 렌더링된다', (tester) async {
      await tester.pumpWidget(_wrap(
        Column(
          children: VViewButtonVariant.values
              .map((v) => VViewButton(label: v.name, variant: v, onPressed: () {}))
              .toList(),
        ),
      ));
      for (final v in VViewButtonVariant.values) {
        expect(findText(v.name), findsOneWidget);
      }
    });
  });

  group('VBotMascot / ScoreRing', () {
    testWidgets('모든 mood 와 머리만 모드가 예외 없이 그려진다', (tester) async {
      await tester.pumpWidget(_wrap(
        Column(
          children: [
            for (final m in VBotMood.values) VBotMascot(size: 60, mood: m),
            const VBotMascot(size: 40, showBody: false),
          ],
        ),
      ));
      expect(find.byType(VBotMascot), findsNWidgets(VBotMood.values.length + 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ScoreRing 은 child 를 가운데 보여주고 애니메이션 후 안정화된다', (tester) async {
      await tester.pumpWidget(_wrap(
        const ScoreRing(progress: 0.85, child: Text('85')),
      ));
      await tester.pumpAndSettle();
      expect(findText('85'), findsOneWidget);
    });

    test('ScoreRing.colorFor 등급 색상', () {
      expect(ScoreRing.colorFor(85), AppColors.primaryContainer);
      expect(ScoreRing.colorFor(65), AppColors.warning);
      expect(ScoreRing.colorFor(10), AppColors.secondaryContainer);
      expect(ScoreRing.colorFor(0), AppColors.surfaceContainerHigh);
    });
  });

  group('VViewBottomNav / VViewChip', () {
    testWidgets('탭하면 index 를 돌려준다', (tester) async {
      int? selected;
      await tester.pumpWidget(_wrap(
        VViewBottomNav(
          items: const [
            VViewNavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: '홈'),
            VViewNavItem(icon: Icons.history, activeIcon: Icons.history, label: '기록'),
          ],
          currentIndex: 0,
          onTap: (i) => selected = i,
        ),
      ));
      await tester.tap(findText('기록'));
      expect(selected, 1);
    });

    testWidgets('VViewChip onTap 동작', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_wrap(
        VViewChip(label: '직무', onTap: () => taps++),
      ));
      await tester.tap(findText('직무'));
      expect(taps, 1);
    });
  });
}
