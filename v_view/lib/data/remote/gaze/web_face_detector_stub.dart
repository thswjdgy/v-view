/// 웹이 아닌 플랫폼용 자리채움 (모바일은 ML Kit 를 쓴다).
class WebFaceDetector {
  /// 이미지 주소의 얼굴에서 두 눈 바깥 꼬리 좌표 [x1, y1, z1, x2, y2, z2] (픽셀), 얼굴이 없으면 null.
  Future<List<double>?> detect(String imageUrl) =>
      throw UnsupportedError('웹에서만 쓸 수 있어요.');
}
