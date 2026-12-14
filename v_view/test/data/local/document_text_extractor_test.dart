import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:v_view/data/local/document/document_text_extractor.dart';

Uint8List _docx(List<String> paragraphs) {
  final body = paragraphs
      .map((p) => '<w:p><w:r><w:t>${_esc(p)}</w:t></w:r></w:p>')
      .join();
  final xml =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
      '<w:body>$body</w:body></w:document>';
  final archive = Archive()
    ..addFile(ArchiveFile.bytes('word/document.xml', utf8.encode(xml)))
    ..addFile(ArchiveFile.bytes('[Content_Types].xml', utf8.encode('<Types/>')));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

String _esc(String s) => s.replaceAll('&', '&amp;').replaceAll('<', '&lt;');

void main() {
  group('DocumentTextExtractor.normalize', () {
    test('연속 공백 정리, 빈 줄은 문단 구분(최대 1개)으로 축약', () {
      const raw = '  첫 줄   입니다 \n\n\n둘째\t줄\n셋째';
      expect(DocumentTextExtractor.normalize(raw), '첫 줄 입니다\n\n둘째 줄\n셋째');
    });

    test('maxChars 초과 시 잘라낸다', () {
      final long = 'a' * (DocumentTextExtractor.maxChars + 50);
      expect(DocumentTextExtractor.normalize(long).length, DocumentTextExtractor.maxChars);
    });
  });

  group('DocumentTextExtractor.extract', () {
    test('txt — UTF-8 한글 텍스트 추출', () {
      final bytes = Uint8List.fromList(utf8.encode('저는 3년차 백엔드 개발자입니다.\nSpring Boot 경험'));
      final text = DocumentTextExtractor.extract(bytes: bytes, extension: 'txt');
      expect(text, '저는 3년차 백엔드 개발자입니다.\nSpring Boot 경험');
    });

    test('docx — 문단(w:p)별 줄바꿈으로 본문 추출', () {
      final bytes = _docx(['자기소개서', '팀워크 향상을 위한 소통 경험 & 성과']);
      final text = DocumentTextExtractor.extract(bytes: bytes, extension: '.DOCX');
      expect(text, '자기소개서\n팀워크 향상을 위한 소통 경험 & 성과');
    });

    test('pdf — syncfusion 으로 만든 PDF 에서 텍스트 추출', () {
      final doc = PdfDocument();
      doc.pages.add().graphics.drawString(
            'Backend developer with Spring Boot',
            PdfStandardFont(PdfFontFamily.helvetica, 14),
          );
      final bytes = Uint8List.fromList(doc.saveSync());
      doc.dispose();

      final text = DocumentTextExtractor.extract(bytes: bytes, extension: 'pdf');
      expect(text, contains('Spring Boot'));
    });

    test('지원하지 않는 확장자는 DocumentParseException', () {
      expect(
        () => DocumentTextExtractor.extract(bytes: Uint8List(0), extension: 'hwp'),
        throwsA(isA<DocumentParseException>()),
      );
    });

    test('본문이 비어 있으면 DocumentParseException', () {
      expect(
        () => DocumentTextExtractor.extract(
            bytes: Uint8List.fromList(utf8.encode('   \n  ')), extension: 'txt'),
        throwsA(isA<DocumentParseException>()),
      );
    });

    test('docx 가 아닌 zip/손상 파일은 DocumentParseException', () {
      expect(
        () => DocumentTextExtractor.extract(
            bytes: Uint8List.fromList([1, 2, 3]), extension: 'docx'),
        throwsA(isA<DocumentParseException>()),
      );
    });
  });
}
