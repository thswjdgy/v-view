import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:v_view/widgets/keep_all_text.dart';

/// 화면의 긴 문장은 KeepAllText(어절 단위 줄바꿈)로 그려져 어절마다 Text 가 따로 생긴다.
/// 이 도우미는 KeepAllText 의 원문까지 비교한다. find.text / find.textContaining 대신 쓴다.
String _plain(Widget w) {
  final raw = switch (w) {
    Text(data: final d?) => d,
    Text(textSpan: final s?) => s.toPlainText(),
    EditableText(controller: final c) => c.text,
    KeepAllText(text: final t) => t,
    _ => null,
  };
  return raw ?? '';
}

bool _isTextLike(Widget w) => w is Text || w is EditableText || w is KeepAllText;

Finder findText(String text) => find.byWidgetPredicate(
      (w) => _isTextLike(w) && _plain(w) == text,
      description: 'text "$text"',
    );

Finder findTextContaining(String part) => find.byWidgetPredicate(
      (w) => _isTextLike(w) && _plain(w).contains(part),
      description: 'text containing "$part"',
    );
