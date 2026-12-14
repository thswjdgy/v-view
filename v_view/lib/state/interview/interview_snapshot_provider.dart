import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/session/interview_snapshot_datasource.dart';
import '../../domain/interview/interview_snapshot.dart';

final interviewSnapshotDatasourceProvider = Provider((_) => InterviewSnapshotDatasource());

/// 진행 중 면접 저장 지점. 앱을 켤 때 남아 있으면 홈에서 복구를 제안한다.
final interviewSnapshotProvider =
    StateNotifierProvider<InterviewSnapshotNotifier, InterviewSnapshot?>((ref) {
  return InterviewSnapshotNotifier(ref.read(interviewSnapshotDatasourceProvider));
});

class InterviewSnapshotNotifier extends StateNotifier<InterviewSnapshot?> {
  final InterviewSnapshotDatasource _ds;
  InterviewSnapshotNotifier(this._ds) : super(_ds.load());

  void save(InterviewSnapshot snapshot) {
    _ds.save(snapshot);
    state = snapshot;
  }

  void clear() {
    _ds.clear();
    state = null;
  }
}
