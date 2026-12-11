import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/theme/app_theme.dart';
import 'package:v_view/widgets/v_view_button.dart';

/// 포트폴리오 VV-02 회귀 방지: 3D 버튼을 누른 채로 있어도
/// "두께 0 테두리 + 둥근 모서리"(hairline border) 오류가 나지 않아야 한다.
void main() {
  for (final variant in VViewButtonVariant.values) {
    testWidgets('${variant.name} 버튼을 누르고 있는 동안 렌더링 오류 없음', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(child: VViewButton(label: '누르기', variant: variant, onPressed: () {})),
        ),
      ));
      final gesture = await tester.startGesture(tester.getCenter(find.text('누르기')));
      // 눌린 상태로 여러 프레임 (애니메이션 80ms 이상)
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect(tester.takeException(), isNull);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });
  }
}
