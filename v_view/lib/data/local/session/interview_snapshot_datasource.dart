import 'package:flutter/foundation.dart' show debugPrint;
import '../../../domain/interview/interview_snapshot.dart';
import '../hive_service.dart';

/// 진행 중 면접 저장 지점 (Hive sessions Box 의 한 칸).
/// 저장 실패가 면접 진행을 막으면 안 되므로 오류는 삼키고 기록만 남긴다.
class InterviewSnapshotDatasource {
  static const _key = 'in_progress';

  void save(InterviewSnapshot snapshot) {
    try {
      HiveService.sessionBox.put(_key, snapshot.toMap());
    } catch (e) {
      debugPrint('[snapshot] 저장 건너뜀: $e');
    }
  }

  InterviewSnapshot? load() {
    try {
      final raw = HiveService.sessionBox.get(_key);
      return raw == null ? null : InterviewSnapshot.fromMap(raw);
    } catch (e) {
      debugPrint('[snapshot] 읽기 건너뜀: $e');
      return null;
    }
  }

  void clear() {
    try {
      HiveService.sessionBox.delete(_key);
    } catch (_) {}
  }
}
