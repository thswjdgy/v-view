import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_tts/flutter_tts.dart';

/// 면접관이 질문을 소리 내어 읽어주는 TTS (InterviewAI 앱의 TtsService 를 옮김).
/// 기기 내장 음성 엔진을 쓰므로 네트워크·API 키가 필요 없다.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    await _tts.setLanguage('ko-KR');
    await _tts.setSpeechRate(0.5); // 플랫폼 기본 속도보다 조금 느리게 (면접관 말투)
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    _ready = true;
  }

  /// 앞에 읽던 문장은 멈추고 [text] 를 읽는다. 음성 엔진이 없으면 조용히 넘어간다.
  Future<void> speak(String text) async {
    try {
      await _init();
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      debugPrint('[tts] 읽기 건너뜀: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
