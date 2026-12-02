import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/history/history_provider.dart';
import '../../state/report/report_provider.dart';
import '../../theme/app_theme.dart';
import '../report/widgets/report_view.dart';

class HistoryDetailScreen extends ConsumerWidget {
  final String reportId;

  const HistoryDetailScreen({super.key, required this.reportId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.read(reportProvider.notifier).loadById(reportId);

    if (report == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('리포트')),
        body: const Center(child: Text('리포트를 불러올 수 없습니다.')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('면접 리포트'),
        actions: [
          IconButton(
            icon: const Icon(Icons.copy_rounded),
            tooltip: '리포트 복사',
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: buildReportShareText(report)),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('리포트가 클립보드에 복사됐습니다.')),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: '기록 삭제',
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: ReportView(report: report, history: ref.watch(historyProvider)),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('기록 삭제'),
        content: const Text('이 세션 기록과 리포트를 삭제합니다. 되돌릴 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('취소'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondaryContainer,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              ref.read(historyProvider.notifier).delete(reportId);
              Navigator.pop(context);
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}
