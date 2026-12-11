import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/history/session_history.dart';
import '../../domain/session_setup/session_input.dart';
import '../../domain/stats/practice_stats.dart';
import '../../domain/report/session_report.dart';
import '../../state/history/history_provider.dart';
import '../../state/report/report_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_card.dart';
import '../report/widgets/gaze_trend_chart.dart';
import 'widgets/history_card.dart';
import '../../widgets/keep_all_text.dart';
import '../../widgets/v_view_button.dart';
import '../session_setup/session_setup_screen.dart';

/// 기록 탭 — 통계 요약 + 응시율 추이 + 유형 필터 + 세션 카드 목록.
class HistoryListScreen extends ConsumerStatefulWidget {
  const HistoryListScreen({super.key});

  @override
  ConsumerState<HistoryListScreen> createState() => _HistoryListScreenState();
}

class _HistoryListScreenState extends ConsumerState<HistoryListScreen> {
  InterviewType? _filter;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(historyProvider);
    final items = _filter == null
        ? all
        : all.where((e) => e.interviewType == _filter).toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('연습 기록'),
        actions: [
          if (all.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: '전체 삭제',
              onPressed: () => _confirmDeleteAll(context),
            ),
        ],
      ),
      body: all.isEmpty
          ? const _EmptyView()
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _StatsRow(items: all),
                      const SizedBox(height: 12),
                      GazeTrendChart(recentSessions: all),
                      _FrequentImprovements(
                        reports: [
                          for (final h in all)
                            ?ref.read(reportLocalDatasource).load(h.id),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _FilterChips(
                        selected: _filter,
                        counts: {
                          for (final t in InterviewType.values)
                            t: all.where((e) => e.interviewType == t).length,
                        },
                        onChanged: (t) => setState(() => _filter = t),
                      ),
                      const SizedBox(height: 12),
                    ]),
                  ),
                ),
                if (items.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          '해당 유형의 기록이 없어요.',
                          style: context.text.bodyMedium?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => FadeInUp(
                          delay: Duration(milliseconds: 40 * i),
                          from: 16,
                          child: HistoryCard(item: items[i]),
                        ),
                        childCount: items.length,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  void _confirmDeleteAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('전체 삭제'),
        content: const Text('모든 면접 기록과 리포트를 삭제합니다. 되돌릴 수 없습니다.'),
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
              ref.read(historyProvider.notifier).deleteAll();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('모든 기록을 삭제했어요.')),
              );
            },
            child: const Text('전체 삭제'),
          ),
        ],
      ),
    );
  }
}

/// 여러 연습에서 반복해서 나온 개선 포인트 (InterviewAI 앱의 취약 영역 태그)
class _FrequentImprovements extends StatelessWidget {
  final List<SessionReport> reports;
  const _FrequentImprovements({required this.reports});

  @override
  Widget build(BuildContext context) {
    final top = PracticeStats.frequentImprovements(reports);
    if (top.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: VViewCard(
        radius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: '자주 나온 개선 포인트', icon: Icons.flag_rounded),
            const SizedBox(height: 6),
            KeepAllText('여러 번 지적된 항목부터 집중해서 연습해 보세요.',
                style: context.text.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (title, count) in top)
                  VViewChip(
                    label: count > 1 ? '$title ×$count' : title,
                    dense: true,
                    color: count > 1
                        ? AppColors.secondaryContainer.withValues(alpha: 0.15)
                        : AppColors.surfaceContainerLow,
                    textColor: count > 1 ? AppColors.secondary : AppColors.onSurfaceVariant,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final List<SessionHistoryItem> items;
  const _StatsRow({required this.items});

  @override
  Widget build(BuildContext context) {
    final avg = PracticeStats.averageGazeRate(items);
    final best = PracticeStats.bestGazeRate(items);
    // 시선을 측정한 기록이 하나도 없으면 0% 대신 '—' (0% 는 "전혀 안 봤다" 로 읽힌다)
    final measured = items.any((e) => e.gazeMeasured);
    String pct(double v) => measured ? '${v.toStringAsFixed(0)}%' : '—';
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: '총 연습',
            value: '${items.length}회',
            icon: Icons.mic_rounded,
            color: AppColors.primaryContainer,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: '평균 응시율',
            value: pct(avg),
            icon: Icons.visibility_rounded,
            color: AppColors.tertiaryContainer,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatTile(
            label: '최고 응시율',
            value: pct(best),
            icon: Icons.emoji_events_rounded,
            color: AppColors.secondaryContainer,
          ),
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return VViewCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: context.text.labelSmall),
        ],
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  final InterviewType? selected;
  final Map<InterviewType, int> counts;
  final ValueChanged<InterviewType?> onChanged;

  const _FilterChips({
    required this.selected,
    required this.counts,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          VViewChip(
            label: '전체 $total',
            selected: selected == null,
            onTap: () => onChanged(null),
          ),
          for (final t in InterviewType.values) ...[
            const SizedBox(width: 8),
            VViewChip(
              label: '${t.shortLabel} ${counts[t] ?? 0}',
              selected: selected == t,
              onTap: () => onChanged(t),
            ),
          ],
        ],
      ),
    );
  }

}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: FadeInUp(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VBotMascot(size: 110, mood: VBotMood.thinking),
              const SizedBox(height: 20),
              Text('아직 연습 기록이 없어요.', style: context.text.headlineSmall),
              const SizedBox(height: 8),
              KeepAllText(
                '첫 모의 면접을 마치면 여기에 기록과 성장 추이가 쌓여요.',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.xxl),
              VViewButton(
                label: '첫 면접 시작하기',
                leadingIcon: Icons.mic_rounded,
                expanded: false,
                height: 48,
                fontSize: 15,
                onPressed: () => startNewSession(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
