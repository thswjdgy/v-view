import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/widgets/v_view_card.dart';

void main() {
  testWidgets('탭할 수 있는 칩은 화면 낭독기에 버튼·선택 상태로 알려진다', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Row(children: [
          VViewChip(label: '직무 면접', selected: true, onTap: () => taps++),
          const VViewChip(label: '장식용'),
        ]),
      ),
    ));
    expect(
      tester.getSemantics(find.byType(VViewChip).first),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );

    await tester.tap(find.text('직무 면접'));
    expect(taps, 1);

    // 탭할 수 없는 장식용 칩은 버튼이 아니다
    expect(tester.getSemantics(find.text('장식용')), isSemantics(isButton: false));
    handle.dispose();
  });
}
