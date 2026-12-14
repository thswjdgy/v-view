// 웹 브라우저용 얼굴 감지 — ML Kit 는 모바일 전용이라 웹에서는 MediaPipe(JS)를 쓴다.
// 웹이 아닌 곳에서는 [WebFaceDetector.detect] 가 [UnsupportedError] 를 던진다.
export 'web_face_detector_stub.dart'
    if (dart.library.js_interop) 'web_face_detector_web.dart';
