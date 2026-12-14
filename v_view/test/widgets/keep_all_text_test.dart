import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/widgets/keep_all_text.dart';

void main() {
  testWidgets('어절 단위로만 줄바꿈 — 어절 하나가 두 줄로 쪼개지지 않는다', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 120,
            child: KeepAllText('카메라 영상은 기기에서 즉시 폐기됩니다.'),
          ),
        ),
      ),
    ));
    // 어절마다 Text 하나 — "폐기됩니다." 가 한 덩어리로 남는다
    expect(find.text('폐기됩니다.'), findsOneWidget);
    expect(find.text('카메라'), findsOneWidget);
    // 여러 줄로 배치됐지만 각 어절은 한 줄 높이
    final word = tester.getSize(find.text('폐기됩니다.'));
    final line = tester.getSize(find.text('카메라')).height;
    expect(word.height, line);
    expect(tester.getSize(find.byType(KeepAllText)).height, greaterThan(line * 1.5));
  });

  testWidgets('화면 낭독기는 원래 문장 하나로 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: KeepAllText('첫 연습이에요! 다음부터 비교해요.')),
    ));
    expect(find.bySemanticsLabel('첫 연습이에요! 다음부터 비교해요.'), findsOneWidget);
    handle.dispose();
  });
}
