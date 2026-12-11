import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/interview/interview_question.dart';
import '../../state/interview/interview_provider.dart';
import '../../state/session_setup/session_setup_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';
import '../common/camera_permission_flow.dart';
import '../common/error_display.dart';
import '../interview/interview_screen.dart';
import '../../widgets/keep_all_text.dart';

/// AI가 만든 질문 미리보기 — designex/stitch_v_view_ai_interview_coach (4)/screen.png
class QuestionListScreen extends ConsumerStatefulWidget {
  const QuestionListScreen({super.key});

  @override
  ConsumerState<QuestionListScreen> createState() =>
      _QuestionListScreenState();
}

class _QuestionListScreenState extends ConsumerState<QuestionListScreen> {
  @override
  void initState() {
    super.initState();
    // reset() 동기 호출 — 첫 build 전에 이전 질문 제거
    ref.read(interviewProvider.notifier).reset();
    WidgetsBinding.instance.addPostFrameCallback((_) => _generate());
  }

  void _generate() {
    final input = ref.read(sessionInputProvider);
    ref.read(interviewProvider.notifier).start(input);
  }

  Future<void> _startFullInterview() async {
    if (!await ensureCameraPermission(context) || !mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const InterviewScreen()),
    );
  }

  /// 질문 하나만 골라 집중 연습
  Future<void> _practiceSingle(int index) async {
    if (!await ensureCameraPermission(context) || !mounted) return;
    ref.read(interviewProvider.notifier).practiceSingle(index);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const InterviewScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final iv = ref.watch(interviewProvider);
    final ready = iv.phase == InterviewPhase.inProgress && iv.questions.isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'v-view',
          style: context.text.headlineLarge?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
      ),
      body: switch (iv.phase) {
        InterviewPhase.loadingQuestions => const _LoadingView(),
        InterviewPhase.idle when iv.errorMessage != null => ErrorDisplay(
            message: iv.errorMessage!,
            onRetry: _generate,
            secondaryLabel: '기본 질문으로 연습하기',
            onSecondary: () => ref
                .read(interviewProvider.notifier)
                .startWithQuestionBank(ref.read(sessionInputProvider)),
          ),
        _ when ready => _QuestionListView(
            questions: iv.questions,
            fromQuestionBank: iv.fromQuestionBank,
            onPractice: _practiceSingle,
          ),
        _ => const _LoadingView(),
      },
      bottomNavigationBar: SafeArea(
        minimum: AppSpacing.bottomBar,
        child: VViewButton(
          label: '전체 면접 시작하기',
          leadingIcon: Icons.play_arrow_rounded,
          onPressed: ready ? _startFullInterview : null,
        ),
      ),
    );
  }
}

// ── Loading ────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const VBotMascot(size: 120, mood: VBotMood.thinking, animate: true),
          const SizedBox(height: 24),
          const CircularProgressIndicator(color: AppColors.primaryContainer, strokeWidth: 3),
          const SizedBox(height: 20),
          Text('V-Bot이 면접 질문을 생성 중이에요...', style: context.text.titleLarge),
          const SizedBox(height: 6),
          Text('자기소개서를 분석하고 있어요 🤔', style: context.text.bodySmall),
        ],
      ),
    );
  }
}

// ── List ───────────────────────────────────────────────────────────────────

class _QuestionListView extends StatelessWidget {
  final List<InterviewQuestion> questions;
  final bool fromQuestionBank;
  final ValueChanged<int> onPractice;
  const _QuestionListView({
    required this.questions,
    required this.fromQuestionBank,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: AppSpacing.pageAboveBar,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fromQuestionBank ? '기본 면접 질문' : 'AI가 만든 면접 질문',
                        style: context.text.headlineMedium),
                    const SizedBox(height: 4),
                    Text(
                      fromQuestionBank
                          ? '자주 나오는 질문으로 준비했어요. 연결되면 맞춤 질문도 만들 수 있어요.'
                          : '자기소개서에서 핵심 질문을 뽑았어요!',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surfaceContainerHigh, width: 2),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: VBotMascot(size: 48, showBody: false, mood: VBotMood.attentive),
                ),
              ),
            ],
          ),
        ),
        VViewBanner(
          icon: Icons.tips_and_updates_rounded,
          margin: const EdgeInsets.only(bottom: 20),
          child: RichText(
            text: TextSpan(
              style: context.text.bodySmall,
              children: const [
                TextSpan(text: '질문별 '),
                TextSpan(
                  text: "'연습하기'",
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
                TextSpan(text: '로 하나씩 집중 연습하거나, '),
                TextSpan(
                  text: "'전체 면접 시작하기'",
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
                TextSpan(text: '로 실전처럼 연속 진행할 수 있어요.'),
              ],
            ),
          ),
        ),
        ...List.generate(questions.length, (i) {
          return FadeInUp(
            delay: Duration(milliseconds: 60 * i),
            from: 16,
            child: _QuestionCard(
              index: i + 1,
              question: questions[i],
              onPractice: () => onPractice(i),
            ),
          );
        }),
      ],
    );
  }
}

// ── Card ───────────────────────────────────────────────────────────────────

class _QuestionCard extends StatelessWidget {
  final int index;
  final InterviewQuestion question;
  final VoidCallback onPractice;

  const _QuestionCard({
    required this.index,
    required this.question,
    required this.onPractice,
  });

  @override
  Widget build(BuildContext context) {
    return VViewCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          // 배경 V-Bot 액센트 (디자인: 카드 우상단 흐린 마스코트)
          Positioned(
            right: -8,
            top: -4,
            child: Opacity(
              opacity: 0.12,
              child: const VBotMascot(size: 72, showBody: false),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    VViewChip(label: 'Q$index', selected: true),
                    const SizedBox(width: 8),
                    Flexible(
                      child: VViewChip(
                        label: question.intent,
                        icon: Icons.track_changes_rounded,
                        dense: true,
                        color: AppColors.secondaryContainer.withValues(alpha: 0.12),
                        textColor: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                KeepAllText(
                  question.text,
                  style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: VViewButton(
                    label: '연습하기',
                    leadingIcon: Icons.mic_rounded,
                    variant: VViewButtonVariant.outline,
                    expanded: false,
                    height: 44,
                    fontSize: 14,
                    onPressed: onPractice,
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
