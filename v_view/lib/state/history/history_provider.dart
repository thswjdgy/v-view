import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/history/session_history.dart';
import '../../data/local/history/history_local_datasource.dart';
import '../../data/local/report/report_local_datasource.dart';

final historyProvider =
    StateNotifierProvider<HistoryNotifier, List<SessionHistoryItem>>((ref) {
  return HistoryNotifier(HistoryLocalDatasource(), ReportLocalDatasource());
});

class HistoryNotifier extends StateNotifier<List<SessionHistoryItem>> {
  final HistoryLocalDatasource _datasource;
  final ReportLocalDatasource _reportDatasource;

  HistoryNotifier(this._datasource, this._reportDatasource) : super([]) {
    load();
  }

  void load() => state = _datasource.loadAll();

  /// 기록 항목과 함께 연결된 리포트 본문도 삭제한다.
  void delete(String id) {
    _datasource.delete(id);
    _reportDatasource.delete(id);
    state = state.where((item) => item.id != id).toList();
  }

  void deleteAll() {
    for (final item in state) {
      _reportDatasource.delete(item.id);
    }
    _datasource.deleteAll();
    state = [];
  }
}
