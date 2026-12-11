import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// MediaPipe Face Landmarker 를 처음 쓸 때 한 번만 불러온다 (약 4MB, 인터넷 필요).
/// 버전을 고정해 CDN 쪽 변경으로 갑자기 깨지지 않게 한다.
const _version = '0.10.21';
const _cdn = 'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@$_version';
const _model =
    'https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task';

/// `window.vviewFace = Promise<(blobUrl) => Promise<number[6] | null>>`
/// 33 = 오른눈 바깥 꼬리, 263 = 왼눈 바깥 꼬리. z 는 x 와 같은 척도의 깊이라 고개 돌림(yaw)을 잴 수 있다.
const _script = '''
window.vviewFace = import("$_cdn/vision_bundle.mjs").then(async (m) => {
  const fileset = await m.FilesetResolver.forVisionTasks("$_cdn/wasm");
  const landmarker = await m.FaceLandmarker.createFromOptions(fileset, {
    baseOptions: { modelAssetPath: "$_model" },
    runningMode: "IMAGE",
    numFaces: 1,
  });
  return async (url) => {
    const img = new Image();
    img.src = url;
    try { await img.decode(); } finally { URL.revokeObjectURL(url); }
    const face = landmarker.detect(img).faceLandmarks[0];
    if (!face) return null;
    const w = img.naturalWidth, h = img.naturalHeight;
    const p = (i) => [face[i].x * w, face[i].y * h, face[i].z * w];
    return [...p(33), ...p(263)];
  };
});
''';

class WebFaceDetector {
  static Future<JSFunction>? _loading;

  static Future<JSFunction> _load() {
    return _loading ??= () async {
      try {
        final script = web.HTMLScriptElement()..text = _script;
        web.document.head!.append(script);
        final promise = globalContext.getProperty<JSPromise<JSFunction>>('vviewFace'.toJS);
        return await promise.toDart.timeout(const Duration(seconds: 30));
      } catch (_) {
        _loading = null; // 다음 면접에서 다시 시도
        rethrow;
      }
    }();
  }

  /// 이미지 주소(blob URL)의 얼굴에서 두 눈 바깥 꼬리 좌표 [x1, y1, z1, x2, y2, z2] (픽셀), 얼굴이 없으면 null.
  /// 주소는 읽은 뒤 해제한다. 라이브러리를 못 불러오면 예외.
  Future<List<double>?> detect(String imageUrl) async {
    final fn = await _load();
    final pending = fn.callAsFunction(null, imageUrl.toJS) as JSPromise<JSAny?>;
    final result = await pending.toDart;
    if (result == null) return null;
    return (result as JSArray<JSNumber>).toDart.map((n) => n.toDartDouble).toList();
  }
}
