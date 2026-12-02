import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../domain/history/session_history.dart';
import '../../../domain/session_setup/session_input.dart';
import '../../../domain/stats/practice_stats.dart';
import '../../../state/history/history_provider.dart';
import '../../../state/report/report_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/score_ring.dart';
import '../../../widgets/v_view_card.dart';
import '../history_detail_screen.dart';

/// 연습 기록 카드 — 홈 "최근 연습 기록"과 기록 탭에서 공용.
/// designex/stitch_v_view_ai_interview_coach (1)/screen.png 하단 카드 레이아웃.
class HistoryCard extends ConsumerWidget {
  const HistoryCard({super.key, required this.item});

  final SessionHistoryItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateStr = DateFormat('yyyy.MM.dd').format(item.createdAt);
    final typeName = switch (item.interviewType) {
      InterviewType.job => '직무면접',
      InterviewType.personality => '인성면접',
      InterviewType.university => '대학입시',
    };
    final durationMin = (item.totalDurationSeconds / 60).ceil();
    final gazeRate = item.gazeRate;
    final color = ScoreRing.colorFor(gazeRate);
    final title = item.company.trim().isEmpty
        ? item.position
        : '${item.company} ${item.position}';

    return VViewCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
      borderColor: AppColors.outlineVariant.withValues(alpha: 0.6),
      onTap: () => _open(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: VViewChip(
                    label: dateStr, dense: true, color: AppColors.surfaceContainer),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: VViewChip(
                  label: typeName,
                  dense: true,
                  color: AppColors.primaryContainer.withValues(alpha: 0.15),
                  textColor: AppColors.onPrimaryContainer,
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded,
                    size: 20, color: AppColors.onSurfaceVariant),
                tooltip: '더보기',
                padding: EdgeInsets.zero,
                onSelected: (v) {
                  if (v == 'delete') _confirmDelete(context, ref);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline_rounded, size: 18),
                        SizedBox(width: 8),
                        Text('기록 삭제'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              title,
              style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 13, color: AppColors.onSurfaceVariant),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  '$durationMin분 진행 · 질문 ${item.totalQuestions}개',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ScoreRing(
                progress: gazeRate / 100,
                size: 40,
                strokeWidth: 4,
                color: color,
                animate: false,
                child: Text(
                  gazeRate.toStringAsFixed(0),
                  style: context.text.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                PracticeStats.gradeLabel(gazeRate),
                style: context.text.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.arrow_forward_rounded,
                    size: 20, color: AppColors.outlineVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, WidgetRef ref) {
    final report = ref.read(reportProvider.notifier).loadById(item.id);
    if (report != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => HistoryDetailScreen(reportId: item.id)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('리포트를 불러올 수 없습니다.')),
      );
    }
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('기록 삭제'),
        content: const Text('이 세션 기록을 삭제합니다. 되돌릴 수 없습니다.'),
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
              ref.read(historyProvider.notifier).delete(item.id);
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}
