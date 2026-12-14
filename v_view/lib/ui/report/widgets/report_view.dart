import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../domain/gaze/gaze_metrics.dart';
import '../../../domain/history/session_history.dart';
import '../../../domain/interview/interview_question.dart';
import '../../../domain/report/report_scores.dart';
import '../../../domain/report/session_report.dart';
import '../../../domain/session_setup/session_input.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/score_ring.dart';
import '../../../widgets/v_bot_mascot.dart';
import '../../../widgets/v_view_card.dart';
import 'gaze_trend_chart.dart';
import '../../../widgets/keep_all_text.dart';

/// 리포트를 클립보드 공유용 일반 텍스트로 변환.
String buildReportShareText(SessionReport report) {
  final typeName = report.interviewType.label;
  final scores = ReportScores.from(report);
  final buf = StringBuffer();
  buf.writeln('v-view 면접 리포트 (${DateFormat('yyyy.MM.dd').format(report.createdAt)})');
  buf.writeln('면접 유형: $typeName');
  buf.writeln('총점: ${scores.totalRounded}점');
  if (scores.gazeMeasured) {
    buf.writeln('화면 응시율: ${report.gazeMetrics.gazeRate.toStringAsFixed(0)}%');
    buf.writeln('시선 분산: ${report.gazeMetrics.distractionCount}회');
  } else {
    buf.writeln('시선: 측정 불가');
  }
  if (report.improvementPoints.isNotEmpty) {
    buf.writeln();
    buf.writeln('개선 포인트');
    for (int i = 0; i < report.improvementPoints.length; i++) {
      final p = report.improvementPoints[i];
      buf.writeln('${i + 1}. ${p.title}: ${p.description}');
    }
  }
  return buf.toString();
}

/// 리포트 본문 — 세션 직후(ReportScreen)와 기록 재열람(HistoryDetailScreen)에서 공용.
/// designex/stitch_v_view_ai_interview_coach (2)/screen.png 레이아웃.
class ReportView extends StatelessWidget {
  const ReportView({
    super.key,
    required this.report,
    this.history = const [],
    this.bottom,
  });

  final SessionReport report;

  /// 연습 기록 전체 — 지난 연습 대비 비교·추이 그래프에 쓴다 (비어 있으면 첫 연습으로 본다)
  final List<SessionHistoryItem> history;

  /// 리포트 아래 추가 위젯 (예: 저장 안내)
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final scores = ReportScores.from(report);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HeroSection(report: report, scores: scores),
        const SizedBox(height: 16),
        _MetricsSection(report: report, scores: scores),
        const SizedBox(height: 16),
        ..._growthSection(),
        if (!report.isAiFeedbackAvailable)
          VViewBanner(
            tone: BannerTone.warning,
            icon: Icons.warning_amber_rounded,
            margin: const EdgeInsets.only(bottom: 16),
            child: KeepAllText('AI 피드백 생성에 실패하여 시선 지표 기반 결과만 제공됩니다.'),
          ),
        _AiFeedbackCard(report: report, scores: scores),
        if (report.improvementPoints.length > 1) ...[
          const SizedBox(height: 16),
          _ImprovementSection(points: report.improvementPoints),
        ],
        if (report.qaList.isNotEmpty) ...[
          const SizedBox(height: 16),
          _QaSection(qaList: report.qaList),
        ],
        if (bottom != null) ...[const SizedBox(height: 16), bottom!],
      ],
    );
  }

  /// 이 리포트 시점까지의 기록 (현재 세션 포함, 시간순)
  List<SessionHistoryItem> _historyUntilReport() {
    final past = history.where((h) => !h.createdAt.isAfter(report.createdAt)).toList();
    if (!past.any((h) => h.id == report.id)) {
      past.add(SessionHistoryItem(
        id: report.id,
        createdAt: report.createdAt,
        interviewType: report.interviewType,
        position: '',
        company: '',
        gazeRate: report.gazeMetrics.gazeRate,
        distractionCount: report.gazeMetrics.distractionCount,
        totalDistractionSeconds: report.gazeMetrics.totalDistractionSeconds,
        gazeMeasured: report.gazeMetrics.quality != GazeQuality.unavailable,
        totalQuestions: report.totalQuestions,
        totalDurationSeconds: report.totalDurationSeconds,
      ));
    }
    past.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return past;
  }

  List<Widget> _growthSection() {
    final all = _historyUntilReport();
    final current = all.last;
    // 시선을 측정하지 못한 연습은 비교·추이에서 뺀다 (0% 가 섞이면 성장이 왜곡된다)
    final measured = all.where((h) => h.gazeMeasured).toList();
    final previous = current.gazeMeasured && measured.length >= 2
        ? measured[measured.length - 2]
        : null;
    return [
      _GrowthCard(current: current, previous: previous),
      if (measured.length >= 2) ...[
        const SizedBox(height: 16),
        GazeTrendChart(recentSessions: measured),
      ],
      const SizedBox(height: 16),
    ];
  }
}

// ── 지난 연습 대비 ─────────────────────────────────────────────────────────

class _GrowthCard extends StatelessWidget {
  final SessionHistoryItem current;
  final SessionHistoryItem? previous;
  const _GrowthCard({required this.current, required this.previous});

  @override
  Widget build(BuildContext context) {
    final prev = previous;
    return VViewCard(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: '지난 연습 대비', icon: Icons.trending_up_rounded),
          const SizedBox(height: 14),
          if (prev == null)
            KeepAllText(
              !current.gazeMeasured
                  ? '이번 연습은 시선을 측정하지 못해 지난 연습과 비교하지 않았어요.'
                  : '첫 연습이에요! 다음 연습부터 지난 기록과 비교해 성장 추이를 보여드려요.',
              style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
            )
          else
            Row(
              children: [
                for (final m in TrendMetric.values) ...[
                  if (m != TrendMetric.values.first) const SizedBox(width: 8),
                  Expanded(child: _DeltaTile(metric: m, current: current, previous: prev)),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _DeltaTile extends StatelessWidget {
  final TrendMetric metric;
  final SessionHistoryItem current;
  final SessionHistoryItem previous;
  const _DeltaTile({required this.metric, required this.current, required this.previous});

  @override
  Widget build(BuildContext context) {
    final now = metric.valueOf(current);
    // 분산 시간 저장 전(구버전) 기록은 비교할 수 없다
    final noData = metric == TrendMetric.distractionSeconds &&
        previous.distractionCount > 0 &&
        previous.totalDistractionSeconds == 0;
    final delta = now - metric.valueOf(previous);
    final same = delta.abs() < 0.05;
    final improved = metric.higherIsBetter ? delta > 0 : delta < 0;
    final color = noData || same
        ? AppColors.onSurfaceVariant
        : improved
            ? AppColors.primary
            : AppColors.secondary;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(metric.label, style: context.text.labelSmall),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              metric.format(now),
              style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              noData ? '비교 불가' : (same ? '변화 없음' : metric.formatDelta(delta)),
              style: context.text.labelMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hero ───────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  final SessionReport report;
  final ReportScores scores;
  const _HeroSection({required this.report, required this.scores});

  @override
  Widget build(BuildContext context) {
    final score = scores.totalRounded;
    final mood = score >= 80
        ? VBotMood.cheering
        : score >= 60
            ? VBotMood.happy
            : VBotMood.attentive;
    final typeName = report.interviewType.label;
    final m = report.totalDurationSeconds ~/ 60;
    final s = report.totalDurationSeconds % 60;
    final duration = m == 0 ? '$s초' : s == 0 ? '$m분' : '$m분 $s초';

    return Column(
      children: [
        Bounce(
          from: 14,
          child: VBotMascot(size: 130, mood: mood),
        ),
        const SizedBox(height: 8),
        VViewCard(
          radius: 20,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            children: [
              Text(
                '모의 면접 결과',
                style: context.text.titleMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              FadeInUp(
                from: 12,
                // 글꼴 배율이 커도 한 줄에 들어오게 축소
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '총점 ',
                        style: context.text.headlineMedium?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        '$score점',
                        style: context.text.displayLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(scores.emoji, style: context.text.displaySmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              KeepAllText(
                scores.message,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  VViewChip(label: typeName, icon: Icons.work_outline_rounded, dense: true),
                  VViewChip(
                      label: '질문 ${report.totalQuestions}개',
                      icon: Icons.quiz_outlined,
                      dense: true),
                  VViewChip(label: duration, icon: Icons.schedule_rounded, dense: true),
                  VViewChip(
                      label: DateFormat('yyyy.MM.dd').format(report.createdAt),
                      icon: Icons.calendar_today_outlined,
                      dense: true),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Metrics ────────────────────────────────────────────────────────────────

class _MetricsSection extends StatelessWidget {
  final SessionReport report;
  final ReportScores scores;
  const _MetricsSection({required this.report, required this.scores});

  @override
  Widget build(BuildContext context) {
    final gaze = report.gazeMetrics;
    final unreliable = gaze.quality != GazeQuality.normal;

    return VViewCard(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: '세부 평가 지표', icon: Icons.bar_chart_rounded),
          const SizedBox(height: 18),
          _MetricBar(
            label: '시선 집중도',
            value: scores.gaze,
            muted: unreliable,
            unavailable: !scores.gazeMeasured,
          ),
          const SizedBox(height: 16),
          _MetricBar(label: '답변 안정감', value: scores.answer),
          const SizedBox(height: 16),
          _MetricBar(label: '표현력', value: scores.expression),
          const SizedBox(height: 18),
          const Divider(),
          const SizedBox(height: 12),
          if (unreliable)
            VViewBanner(
              tone: BannerTone.warning,
              icon: Icons.visibility_off_outlined,
              margin: const EdgeInsets.only(bottom: 12),
              child: KeepAllText(
                (gaze.quality == GazeQuality.unavailable
                        ? '측정 불가 — 얼굴 감지율이 낮아 시선 지표를 신뢰할 수 없어요. 밝은 곳에서 카메라를 정면으로 두고 다시 연습해 보세요.'
                        : '참고용 — 얼굴 감지율이 낮아 시선 지표는 참고만 해주세요.')
                    ,
              ),
            ),
          _DetailRow(
              icon: Icons.visibility_off_rounded,
              label: '시선 분산 횟수',
              value: scores.gazeMeasured ? '${gaze.distractionCount}회' : '—'),
          _DetailRow(
              icon: Icons.timelapse_rounded,
              label: '시선 분산 총 시간',
              value: scores.gazeMeasured
                  ? '${gaze.totalDistractionSeconds.toStringAsFixed(1)}초'
                  : '—'),
          _DetailRow(
              icon: Icons.hourglass_bottom_rounded,
              label: '최장 분산 시간',
              value: scores.gazeMeasured
                  ? '${gaze.maxDistractionSeconds.toStringAsFixed(1)}초'
                  : '—'),
        ],
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  final String label;
  final double value;
  final bool muted;

  /// 측정하지 못한 지표 — 값 대신 "—", 배지는 "측정 불가"
  final bool unavailable;
  const _MetricBar({
    required this.label,
    required this.value,
    this.muted = false,
    this.unavailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final pct = unavailable ? 0.0 : value.clamp(0.0, 100.0);
    final color = muted ? AppColors.warning : AppColors.primaryContainer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleSmall,
                    ),
                  ),
                  if (muted) ...[
                    const SizedBox(width: 6),
                    VViewChip(
                      label: unavailable ? '측정 불가' : '참고용',
                      dense: true,
                      color: AppColors.warning,
                      textColor: Colors.white,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              unavailable ? '—' : '${pct.round()}%',
              style: context.text.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: muted ? AppColors.warning : AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: pct / 100),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOut,
          builder: (_, val, _) => ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: val,
              minHeight: 12,
              backgroundColor: AppColors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: context.text.bodySmall),
          ),
          Text(value,
              style: context.text.bodySmall?.copyWith(
                  fontWeight: FontWeight.w800, color: AppColors.onSurface)),
        ],
      ),
    );
  }
}

// ── AI feedback ────────────────────────────────────────────────────────────

class _AiFeedbackCard extends StatelessWidget {
  final SessionReport report;
  final ReportScores scores;
  const _AiFeedbackCard({required this.report, required this.scores});

  @override
  Widget build(BuildContext context) {
    return VViewCard(
      radius: 20,
      color: AppColors.surfaceContainerLow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: VBotMascot(size: 28, showBody: false, mood: VBotMood.attentive),
                ),
              ),
              const SizedBox(width: 10),
              Text('AI 피드백', style: context.text.headlineSmall),
            ],
          ),
          const SizedBox(height: 16),
          _FeedbackItem(
            icon: Icons.thumb_up_rounded,
            title: '잘한 점',
            content: scores.strengthText,
            accent: AppColors.primaryContainer,
            titleColor: AppColors.primary,
          ),
          const SizedBox(height: 12),
          _FeedbackItem(
            icon: Icons.trending_up_rounded,
            title: '개선할 점',
            content: scores.improvementText(report),
            accent: AppColors.secondaryContainer,
            titleColor: AppColors.secondary,
          ),
        ],
      ),
    );
  }
}

class _FeedbackItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String content;
  final Color accent;
  final Color titleColor;

  const _FeedbackItem({
    required this.icon,
    required this.title,
    required this.content,
    required this.accent,
    required this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: accent, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accent),
              const SizedBox(width: 6),
              Text(
                title,
                style: context.text.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: titleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          KeepAllText(
            content,
            style: context.text.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Improvement TOP3 ───────────────────────────────────────────────────────

class _ImprovementSection extends StatelessWidget {
  final List<ImprovementPoint> points;
  const _ImprovementSection({required this.points});

  @override
  Widget build(BuildContext context) {
    return VViewCard(
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: '개선 포인트 TOP3', icon: Icons.flag_rounded),
          const SizedBox(height: 14),
          ...points.asMap().entries.map((e) {
            final rank = e.key + 1;
            final p = e.value;
            return Padding(
              padding: EdgeInsets.only(bottom: rank == points.length ? 0 : 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: rank == 1
                          ? AppColors.secondaryContainer
                          : AppColors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$rank',
                      style: context.text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, style: context.text.titleMedium),
                        const SizedBox(height: 4),
                        KeepAllText(p.description,
                            style: context.text.bodyMedium?.copyWith(
                                color: AppColors.onSurfaceVariant)),
                        const SizedBox(height: 6),
                        VViewChip(
                          label: '근거: ${p.evidenceMetric}',
                          icon: Icons.insights_rounded,
                          dense: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── 질문별 AI 평가 ────────────────────────────────────────────────────────

class _EvaluationDetail extends StatelessWidget {
  final AnswerEvaluation evaluation;
  const _EvaluationDetail({required this.evaluation});

  @override
  Widget build(BuildContext context) {
    final e = evaluation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (e.good.isNotEmpty)
          _EvalLine(
            icon: Icons.thumb_up_rounded,
            color: AppColors.primary,
            title: '잘한 점',
            text: e.good,
          ),
        if (e.improve.isNotEmpty)
          _EvalLine(
            icon: Icons.trending_up_rounded,
            color: AppColors.secondary,
            title: '아쉬운 점',
            text: e.improve,
          ),
        if (e.betterAnswer.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primaryContainer.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb_rounded, size: 16, color: AppColors.warning),
                    const SizedBox(width: 6),
                    Text('이렇게 답해 보세요 (STAR)', style: context.text.labelMedium),
                  ],
                ),
                const SizedBox(height: 6),
                KeepAllText(e.betterAnswer,
                    style: context.text.bodyMedium?.copyWith(height: 1.6)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _EvalLine extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String text;
  const _EvalLine({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 6),
              Text(title, style: context.text.labelMedium?.copyWith(color: color)),
            ],
          ),
          const SizedBox(height: 4),
          KeepAllText(text, style: context.text.bodyMedium),
        ],
      ),
    );
  }
}

// ── Q&A ────────────────────────────────────────────────────────────────────

class _QaSection extends StatelessWidget {
  final List<QuestionAnswer> qaList;
  const _QaSection({required this.qaList});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4),
          child: SectionHeader(title: '질문 & 답변 요약', icon: Icons.question_answer_rounded),
        ),
        const SizedBox(height: 12),
        ...qaList.asMap().entries.map(
              (e) => _QaItem(index: e.key + 1, qa: e.value),
            ),
      ],
    );
  }
}

class _QaItem extends StatefulWidget {
  final int index;
  final QuestionAnswer qa;
  const _QaItem({required this.index, required this.qa});

  @override
  State<_QaItem> createState() => _QaItemState();
}

class _QaItemState extends State<_QaItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final qa = widget.qa;
    final answered = qa.userAnswer.trim().isNotEmpty;
    final secs = qa.answerDurationSeconds;
    final timeLabel = secs <= 0
        ? null
        : secs >= 60
            // 칩 폭이 좁아 1분 이상은 시계 형식으로 짧게 (예: 1:05)
            ? '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}'
            : '$secs초';

    return VViewCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      onTap: () => setState(() => _open = !_open),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                VViewChip(
                  label: qa.question.isFollowUp ? '꼬리 Q${widget.index}' : 'Q${widget.index}',
                  selected: true,
                  dense: true,
                  color: qa.question.isFollowUp ? AppColors.secondaryContainer : null,
                  textColor: qa.question.isFollowUp ? Colors.white : null,
                ),
                const SizedBox(width: 8),
                if (timeLabel != null)
                  Flexible(
                    child: VViewChip(
                        label: timeLabel, icon: Icons.schedule_rounded, dense: true),
                  ),
                if (qa.evaluation != null) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: VViewChip(
                      label: '${qa.evaluation!.score}점',
                      icon: Icons.grade_rounded,
                      dense: true,
                      color: ScoreRing.colorFor(qa.evaluation!.score.toDouble())
                          .withValues(alpha: 0.15),
                      textColor: AppColors.onSurface,
                    ),
                  ),
                ],
                const Spacer(),
                Icon(
                  answered ? Icons.check_circle_rounded : Icons.remove_circle_outline_rounded,
                  size: 18,
                  color: answered ? AppColors.primaryContainer : AppColors.outlineVariant,
                ),
                const SizedBox(width: 4),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(Icons.expand_more_rounded,
                      color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              qa.question.text,
              maxLines: _open ? null : 2,
              overflow: _open ? null : TextOverflow.ellipsis,
              style: context.text.titleMedium,
            ),
            if (qa.aiSummary != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.auto_awesome_rounded, size: 15, color: AppColors.primary),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      qa.aiSummary!,
                      maxLines: _open ? null : 2,
                      overflow: _open ? null : TextOverflow.ellipsis,
                      style: context.text.bodySmall?.copyWith(color: AppColors.onSurface),
                    ),
                  ),
                ],
              ),
            ],
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState:
                  _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
              firstChild: const SizedBox(width: double.infinity),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '평가 포인트 · ${qa.question.intent}',
                        style: context.text.labelMedium?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '내 답변',
                        style: context.text.labelMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      KeepAllText(
                        answered ? qa.userAnswer : '(답변 없음)',
                        style: context.text.bodyMedium?.copyWith(
                          height: 1.6,
                          color: answered
                              ? AppColors.onSurface
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                      if (qa.evaluation != null) _EvaluationDetail(evaluation: qa.evaluation!),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
