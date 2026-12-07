import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/stats/practice_stats.dart';
import '../../state/auth/auth_provider.dart' show authStateProvider;
import '../../state/history/history_provider.dart';
import '../../state/report/report_provider.dart';
import '../../state/settings/settings_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/score_ring.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';
import '../history/widgets/history_card.dart';
import 'widgets/recovery_card.dart';
import '../../widgets/keep_all_text.dart';

/// 홈 탭 — designex/stitch_v_view_ai_interview_coach (1)/screen.png
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onStartPractice,
    required this.onViewAllHistory,
    required this.onOpenProfile,
  });

  final VoidCallback onStartPractice;
  final VoidCallback onViewAllHistory;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(historyProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final settings = ref.watch(settingsProvider);
    final name = _displayName(user?.displayName, user?.email);

    // 리포트 화면의 총점과 같은 기준으로 최근 5회 평균을 낸다
    final reports = [
      for (final h in items.take(5)) ?ref.read(reportLocalDatasource).load(h.id),
    ];
    final avgScore = PracticeStats.averageTotalScore(reports);
    final streak = PracticeStats.streakDays(items);
    final thisWeek = PracticeStats.sessionsThisWeek(items);
    final recent = items.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surfaceContainerHigh, width: 2),
              ),
              child: const Padding(
                padding: EdgeInsets.all(3),
                child: VBotMascot(size: 26, showBody: false, mood: VBotMood.attentive),
              ),
            ),
          ),
        ),
        title: const _Wordmark(),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '마이',
            onPressed: onOpenProfile,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const RecoveryCard(),
            Text(
              name == null
                  ? '안녕하세요 👋\n오늘도 연습해볼까요?'
                  : '안녕하세요, $name님 👋\n오늘도 연습해볼까요?',
              style: context.text.headlineLarge,
            ),
            const SizedBox(height: 20),
            _WeeklyGoalCard(
              avgScore: avgScore,
              streak: streak,
              thisWeek: thisWeek,
              goal: settings.weeklyGoal,
            ),
            const SizedBox(height: 16),
            _CtaCard(onTap: onStartPractice),
            const SizedBox(height: 28),
            SectionHeader(
              title: '최근 연습 기록',
              actionLabel: recent.isEmpty ? null : '전체보기',
              onAction: onViewAllHistory,
            ),
            const SizedBox(height: 12),
            if (recent.isEmpty)
              _EmptyHistory(onStart: onStartPractice)
            else
              ...recent.map((item) => HistoryCard(item: item)),
          ],
        ),
      ),
    );
  }

  static String? _displayName(String? displayName, String? email) {
    if (displayName != null && displayName.trim().isNotEmpty) return displayName.trim();
    if (email != null && email.contains('@')) return email.split('@').first;
    return null;
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Text(
      'v-view',
      style: context.text.headlineLarge?.copyWith(
        color: AppColors.primary,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
        height: 1.2,
      ),
    );
  }
}

// ── 주간 목표 진행도 카드 ───────────────────────────────────────────────────
class _WeeklyGoalCard extends StatelessWidget {
  final double avgScore;
  final int streak;
  final int thisWeek;
  final int goal;

  const _WeeklyGoalCard({
    required this.avgScore,
    required this.streak,
    required this.thisWeek,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal == 0 ? 0.0 : (thisWeek / goal).clamp(0.0, 1.0);
    final reached = thisWeek >= goal;

    return VViewCard(
      radius: 24,
      color: AppColors.surfaceContainerLow,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('주간 목표 진행도', style: context.text.titleMedium),
              ),
              if (streak > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                        color: AppColors.secondaryContainer.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 15, color: AppColors.secondaryContainer),
                      const SizedBox(width: 3),
                      Text(
                        '$streak일 연속!',
                        style: context.text.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('최근 평균 점수', style: context.text.bodySmall),
                    const SizedBox(height: 6),
                    if (avgScore == 0)
                      // 기록이 없으면 큰 "—" 대신 안내
                      Text(
                        '첫 연습을 마치면\n여기에 점수가 보여요',
                        style: context.text.bodyMedium?.copyWith(
                          color: AppColors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          avgScore.toStringAsFixed(0),
                          style: context.text.displayMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '점',
                          style: context.text.titleLarge?.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      reached
                          ? '이번 주 목표 달성! 🎉'
                          : '이번 주 $thisWeek / $goal회 연습',
                      style: context.text.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: reached ? AppColors.primary : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              ScoreRing(
                progress: progress,
                size: 96,
                strokeWidth: 10,
                color: reached ? AppColors.primaryContainer : AppColors.primary,
                trackColor: AppColors.surfaceContainerHighest,
                child: Icon(
                  Icons.emoji_events_rounded,
                  size: 34,
                  color: reached ? AppColors.primaryContainer : AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── AI 모의면접 CTA 카드 ───────────────────────────────────────────────────
class _CtaCard extends StatelessWidget {
  final VoidCallback onTap;
  const _CtaCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return VViewCard(
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          const VViewChip(
            label: 'AI 모의면접',
            dense: true,
            color: AppColors.tertiaryFixed,
            textColor: AppColors.onTertiaryFixedVariant,
          ),
          const SizedBox(height: 12),
          Text(
            '실전처럼 완벽하게\n준비해볼까요?',
            textAlign: TextAlign.center,
            style: context.text.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'V-Bot이 맞춤형 질문과 피드백으로\n면접 실력을 높여드려요.',
            textAlign: TextAlign.center,
            style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          VViewButton(
            label: '면접 연습 시작하기',
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: onTap,
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 132,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 150,
                  height: 122,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.surfaceContainer),
                  ),
                ),
                const Positioned(
                  bottom: 8,
                  child: VBotMascot(size: 88, mood: VBotMood.cheering, animate: true),
                ),
                Positioned(
                  top: 0,
                  left: 24,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(14),
                        topRight: Radius.circular(14),
                        bottomRight: Radius.circular(14),
                        bottomLeft: Radius.circular(4),
                      ),
                      border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.5)),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.cardShadow,
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      '화이팅! 🎯',
                      style: context.text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── 빈 상태 ────────────────────────────────────────────────────────────────
class _EmptyHistory extends StatelessWidget {
  final VoidCallback onStart;
  const _EmptyHistory({required this.onStart});

  @override
  Widget build(BuildContext context) {
    return VViewCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      borderColor: AppColors.outlineVariant.withValues(alpha: 0.6),
      child: Column(
        children: [
          const VBotMascot(size: 72, mood: VBotMood.thinking),
          const SizedBox(height: 12),
          Text('아직 연습 기록이 없어요.', style: context.text.titleMedium),
          const SizedBox(height: 4),
          KeepAllText(
            '첫 모의 면접을 시작하면 여기에 기록이 쌓여요!',
            textAlign: TextAlign.center,
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 16),
          VViewButton(
            label: '첫 면접 시작하기',
            variant: VViewButtonVariant.outline,
            height: 48,
            fontSize: 15,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
