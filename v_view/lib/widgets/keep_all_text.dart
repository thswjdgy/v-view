import 'package:flutter/material.dart';

/// 한국어 문장을 띄어쓰기(어절) 단위로만 줄바꿈하는 텍스트 — CSS 의 `word-break: keep-all`.
///
/// Flutter 의 Text 는 한국어를 글자 단위로 줄바꿈해 "즉시 폐 / 기됩니다" 처럼 단어 중간에서
/// 끊긴다. 보이지 않는 문자를 끼워 넣는 방식은 웹에서 글자마다 폭이 생겨 자간이 벌어지므로,
/// 어절마다 Text 를 만들어 Wrap 으로 배치한다. 화면 낭독기는 원래 문장 하나로 읽는다.
///
/// 줄 수를 자르는(maxLines·말줄임) 곳에는 일반 Text 를 쓴다.
class KeepAllText extends StatelessWidget {
  const KeepAllText(this.text, {super.key, this.style, this.textAlign});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final scaler = MediaQuery.textScalerOf(context);
    // 어절 사이 간격 = 이 글꼴의 공백 한 칸 폭
    final space = (TextPainter(
      text: TextSpan(text: ' ', style: effective),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout())
        .width;

    final align = textAlign ?? DefaultTextStyle.of(context).textAlign ?? TextAlign.start;
    final (wrapAlign, crossAlign) = switch (align) {
      TextAlign.center => (WrapAlignment.center, CrossAxisAlignment.center),
      TextAlign.end || TextAlign.right => (WrapAlignment.end, CrossAxisAlignment.end),
      _ => (WrapAlignment.start, CrossAxisAlignment.start),
    };
    final lineHeight = (effective.fontSize ?? 14) * (effective.height ?? 1.4);

    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: crossAlign,
          children: [
            for (final paragraph in text.split('\n'))
              if (paragraph.trim().isEmpty)
                SizedBox(height: scaler.scale(lineHeight))
              else
                Wrap(
                  alignment: wrapAlign,
                  spacing: space,
                  children: [
                    for (final word in paragraph.split(' '))
                      if (word.isNotEmpty) Text(word, style: effective),
                  ],
                ),
          ],
        ),
      ),
    );
  }
}
