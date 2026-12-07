import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../domain/interview/interview_snapshot.dart';
import '../../../state/gaze/gaze_provider.dart';
import '../../../state/interview/interview_provider.dart';
import '../../../state/interview/interview_snapshot_provider.dart';
import '../../../state/session_setup/session_setup_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/v_view_button.dart';
import '../../../widgets/v_view_card.dart';
import '../../common/camera_permission_flow.dart';
import '../../interview/interview_screen.dart';
import '../../report/report_screen.dart';
import '../../../widgets/keep_all_text.dart';

/// 앱이 강제 종료돼 끝내지 못한 면접이 있으면 홈 맨 위에 띄우는 복구 카드 (명세 6.4.3).
class RecoveryCard extends ConsumerWidget {
  const RecoveryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(interviewSnapshotProvider);
    if (snapshot == null || !snapshot.isRecoverable(DateTime.now())) {
      return const SizedBox.shrink();
    }
    final when = DateFormat('M월 d일 HH:mm').format(snapshot.savedAt);
    final remaining = snapshot.questions.length - snapshot.currentIndex;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: VViewCard(
        radius: 20,
        color: AppColors.warning.withValues(alpha: 0.08),
        borderColor: AppColors.warning.withValues(alpha: 0.4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.restore_rounded, color: AppColors.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('끝내지 못한 면접이 있어요', style: context.text.titleLarge),
                ),
                IconButton(
                  tooltip: '기록 지우기',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => ref.read(interviewSnapshotProvider.notifier).clear(),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '$when · ${snapshot.input.position} · 답변 ${snapshot.answeredCount}개 저장됨'
              '${remaining > 0 ? ' · 남은 질문 $remaining개' : ''}',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: 4),
            KeepAllText(
              '시선 지표는 앱이 꺼지며 사라져 리포트에 "측정 불가"로 표시돼요.',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (remaining > 0) ...[
                  Expanded(
                    child: VViewButton(
                      label: '이어서 면접',
                      height: 48,
                      fontSize: 15,
                      onPressed: () => _resume(context, ref, snapshot),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: VViewButton(
                    label: '리포트 만들기',
                    variant: VViewButtonVariant.outline,
                    height: 48,
                    fontSize: 15,
                    onPressed: () => _report(context, ref, snapshot),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _prepare(WidgetRef ref, InterviewSnapshot s) {
    ref.read(sessionInputProvider.notifier).update(s.input);
    ref.read(gazeProvider.notifier).reset();
  }

  Future<void> _resume(BuildContext context, WidgetRef ref, InterviewSnapshot s) async {
    if (!await ensureCameraPermission(context) || !context.mounted) return;
    _prepare(ref, s);
    ref.read(interviewProvider.notifier).restore(s, forReport: false);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const InterviewScreen()));
  }

  void _report(BuildContext context, WidgetRef ref, InterviewSnapshot s) {
    _prepare(ref, s);
    ref.read(interviewProvider.notifier).restore(s, forReport: true);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportScreen()));
  }
}
