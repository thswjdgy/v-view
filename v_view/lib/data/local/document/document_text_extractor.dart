import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

class DocumentParseException implements Exception {
  final String message;
  const DocumentParseException(this.message);
  @override
  String toString() => message;
}

/// 자기소개서 파일(PDF / Word / 텍스트)에서 본문 텍스트만 추출한다.
///
/// 파일 자체는 저장하지 않으며, 추출된 텍스트만 세션 입력으로 넘긴다
/// (개인정보 처리 원칙: 원본 파일/영상 저장 금지).
abstract final class DocumentTextExtractor {
  static const supportedExtensions = ['pdf', 'docx', 'txt'];

  /// 텍스트가 이보다 길면 잘라서 반환 (SessionInput 자기소개서 상한과 맞춤)
  static const maxChars = 1000;

  static String extract({
    required Uint8List bytes,
    required String extension,
  }) {
    final ext = extension.toLowerCase().replaceFirst('.', '');
    final raw = switch (ext) {
      'txt' => _fromText(bytes),
      'docx' => _fromDocx(bytes),
      'pdf' => _fromPdf(bytes),
      _ => throw DocumentParseException(
          '지원하지 않는 형식입니다. (PDF, Word(.docx), 텍스트(.txt)만 가능)'),
    };
    final text = normalize(raw);
    if (text.isEmpty) {
      throw const DocumentParseException(
          '문서에서 텍스트를 찾지 못했어요. 스캔 이미지 PDF라면 직접 입력해 주세요.');
    }
    return text;
  }

  /// 공백/빈 줄 정리 + 길이 제한.
  static String normalize(String raw) {
    final lines = raw
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'[ \t ]+'), ' ').trim())
        .toList();

    final buf = StringBuffer();
    var blank = false;
    for (final l in lines) {
      if (l.isEmpty) {
        blank = true;
        continue;
      }
      if (buf.isNotEmpty) buf.write(blank ? '\n\n' : '\n');
      buf.write(l);
      blank = false;
    }
    final text = buf.toString().trim();
    return text.length > maxChars ? text.substring(0, maxChars) : text;
  }

  static String _fromText(Uint8List bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      // UTF-8 이 아니면 Latin-1 로 최대한 복구
      return latin1.decode(bytes);
    }
  }

  static String _fromDocx(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const DocumentParseException('Word 파일을 열 수 없어요. (.docx 형식만 지원)');
    }
    final entry = archive.findFile('word/document.xml');
    if (entry == null) {
      throw const DocumentParseException('Word 문서 본문(document.xml)을 찾지 못했어요.');
    }
    final doc = XmlDocument.parse(utf8.decode(entry.content));

    // 문단(w:p) 단위로 줄바꿈, 문단 안의 텍스트 런(w:t)은 이어 붙인다.
    final buf = StringBuffer();
    for (final p in doc.findAllElements('p', namespaceUri: '*')) {
      final text = p
          .findAllElements('t', namespaceUri: '*')
          .map((t) => t.innerText)
          .join();
      buf.writeln(text);
    }
    return buf.toString();
  }

  static String _fromPdf(Uint8List bytes) {
    final PdfDocument doc;
    try {
      doc = PdfDocument(inputBytes: bytes);
    } catch (_) {
      throw const DocumentParseException('PDF 파일을 열 수 없어요. 암호가 걸린 파일은 지원하지 않아요.');
    }
    try {
      return PdfTextExtractor(doc).extractText(layoutText: true);
    } finally {
      doc.dispose();
    }
  }
}
