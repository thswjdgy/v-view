import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../domain/history/session_history.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/v_view_card.dart';

/// 추이 그래프에서 고를 수 있는 시선 지표 (명세 3: 응시율/분산 횟수/분산 지속 시간)
enum TrendMetric {
  gazeRate('응시율', '%', higherIsBetter: true),
  distractionCount('분산 횟수', '회', higherIsBetter: false),
  distractionSeconds('분산 시간', '초', higherIsBetter: false);

  const TrendMetric(this.label, this.unit, {required this.higherIsBetter});

  final String label;
  final String unit;
  final bool higherIsBetter;

  double valueOf(SessionHistoryItem item) => switch (this) {
        TrendMetric.gazeRate => item.gazeRate,
        TrendMetric.distractionCount => item.distractionCount.toDouble(),
        TrendMetric.distractionSeconds => item.totalDistractionSeconds,
      };

  /// 값 표시 (예: 85%, 3회, 4.5초)
  String format(double v) => switch (this) {
        TrendMetric.gazeRate => '${v.toStringAsFixed(0)}%',
        TrendMetric.distractionCount => '${v.round()}회',
        TrendMetric.distractionSeconds => '${v.toStringAsFixed(1)}초',
      };

  /// 변화량 표시 (예: +5%p, -2회, -1.5초)
  String formatDelta(double d) {
    final sign = d > 0 ? '+' : (d < 0 ? '-' : '±');
    final abs = d.abs();
    return switch (this) {
      TrendMetric.gazeRate => '$sign${abs.toStringAsFixed(0)}%p',
      TrendMetric.distractionCount => '$sign${abs.round()}회',
      TrendMetric.distractionSeconds => '$sign${abs.toStringAsFixed(1)}초',
    };
  }
}

/// 최근 5회 시선 지표 추이 (기록 탭·리포트). 입력은 최신순 목록이어도 되며 내부에서 시간순 정렬.
class GazeTrendChart extends StatefulWidget {
  final List<SessionHistoryItem> recentSessions;
  final String title;

  const GazeTrendChart({
    super.key,
    required this.recentSessions,
    this.title = '최근 시선 지표 추이',
  });

  @override
  State<GazeTrendChart> createState() => _GazeTrendChartState();
}

class _GazeTrendChartState extends State<GazeTrendChart> {
  TrendMetric _metric = TrendMetric.gazeRate;

  @override
  Widget build(BuildContext context) {
    // 시선을 측정하지 못한 연습(0%)은 추이에서 뺀다
    final sorted = widget.recentSessions.where((s) => s.gazeMeasured).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final sessions = sorted.length > 5 ? sorted.sublist(sorted.length - 5) : sorted;

    if (sessions.length < 2) {
      return VViewCard(
        radius: 20,
        child: Row(
          children: [
            const Icon(Icons.show_chart_rounded, color: AppColors.outlineVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '2회 이상 연습하면 시선 지표 추이 그래프가 표시돼요.',
                style: context.text.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    final metric = _metric;
    final values = sessions.map(metric.valueOf).toList();
    final spots = [
      for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i]),
    ];
    final delta = values.last - values.first;
    final improved = metric.higherIsBetter ? delta >= 0 : delta <= 0;

    // 응시율은 0~100 고정, 나머지는 최댓값에 여유를 두고 4칸으로 나눈다.
    final maxY = metric == TrendMetric.gazeRate
        ? 100.0
        : math.max(4.0, (values.reduce(math.max) * 1.25).ceilToDouble());
    final interval = maxY / 4;

    return VViewCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(16, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: SectionHeader(title: widget.title, icon: Icons.show_chart_rounded),
                ),
                VViewChip(
                  label: metric.formatDelta(delta),
                  icon: improved ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  dense: true,
                  color: improved
                      ? AppColors.primaryContainer.withValues(alpha: 0.15)
                      : AppColors.secondaryContainer.withValues(alpha: 0.15),
                  textColor: improved ? AppColors.primary : AppColors.secondary,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 14),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in TrendMetric.values)
                  VViewChip(
                    label: m.label,
                    dense: true,
                    selected: m == metric,
                    onTap: () => setState(() => _metric = m),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 150,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY,
                minX: 0,
                maxX: (sessions.length - 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AppColors.surfaceContainerHigh,
                    strokeWidth: 1,
                  ),
                  drawVerticalLine: false,
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AppColors.inverseSurface,
                    getTooltipItems: (spots) => spots
                        .map((s) => LineTooltipItem(
                              metric.format(s.y),
                              const TextStyle(
                                color: AppColors.onInverseSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ))
                        .toList(),
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: interval,
                      getTitlesWidget: (v, _) => Text(
                        metric == TrendMetric.gazeRate
                            ? '${v.toInt()}%'
                            : '${v.toStringAsFixed(0)}${metric.unit}',
                        style: context.text.labelSmall,
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= sessions.length || v != idx) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text('${idx + 1}회', style: context.text.labelSmall),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.3,
                    preventCurveOverShooting: true,
                    color: AppColors.primaryContainer,
                    barWidth: 3,
                    dotData: FlDotData(
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 4.5,
                        color: AppColors.primaryContainer,
                        strokeWidth: 2.5,
                        strokeColor: Colors.white,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.primaryContainer.withValues(alpha: 0.25),
                          AppColors.primaryContainer.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
