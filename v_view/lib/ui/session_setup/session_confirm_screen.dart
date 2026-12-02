import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/session_setup/session_input.dart';
import '../../state/session_setup/session_setup_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';
import '../questions/question_list_screen.dart';

class SessionConfirmScreen extends ConsumerWidget {
  const SessionConfirmScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final input = ref.watch(sessionInputProvider);
    final typeName = switch (input.type) {
      InterviewType.job => '직무면접',
      InterviewType.personality => '인성면접',
      InterviewType.university => '대학입시면접',
    };
    final isUniv = input.type == InterviewType.university;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('면접 시작 전 확인')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const VBotMascot(size: 64, mood: VBotMood.attentive),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '입력하신 내용으로\n질문을 준비할게요!',
                    style: context.text.headlineMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            VViewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: '세션 정보', icon: Icons.assignment_outlined),
                  const SizedBox(height: 12),
                  _InfoRow(label: '면접 유형', value: typeName),
                  _InfoRow(label: isUniv ? '지원 전공' : '지원 직무', value: input.position),
                  _InfoRow(label: isUniv ? '지원 학교' : '지원 회사', value: input.company),
                  _InfoRow(
                    label: '자기소개서',
                    value: input.selfIntroduction.length > 80
                        ? '${input.selfIntroduction.substring(0, 80)}…'
                        : input.selfIntroduction,
                  ),
                  _InfoRow(label: '면접관', value: '${input.style.label} (${input.style.desc})'),
                  _InfoRow(label: '질문 수', value: '${input.questionCount}개'),
                  _InfoRow(label: '답변 시간', value: '질문당 ${input.timerMinutes}분'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            VViewCard(
              color: AppColors.surfaceContainerLow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.shield_outlined, size: 20, color: AppColors.warning),
                      const SizedBox(width: 6),
                      Text('개인정보 처리 안내', style: context.text.titleLarge),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _BulletRow(text: '카메라 영상은 기기에서 실시간 시선 분석 후 즉시 폐기됩니다.'),
                  const _BulletRow(text: '원본 영상·오디오·업로드 파일은 저장되지 않습니다.'),
                  const _BulletRow(text: '저장 항목: 입력 텍스트, 시선 지표, 리포트 (기기 로컬만)'),
                  const _BulletRow(text: '저장된 기록은 마이 탭에서 언제든 삭제할 수 있습니다.'),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            VViewButton(
              label: 'AI 질문 생성하고 시작하기',
              leadingIcon: Icons.auto_awesome_rounded,
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const QuestionListScreen()),
              ),
            ),
            const SizedBox(height: 10),
            VViewButton(
              label: '돌아가서 수정',
              variant: VViewButtonVariant.outline,
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(label,
                style: context.text.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(value, style: context.text.bodyMedium),
          ),
        ],
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  final String text;
  const _BulletRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 6, color: AppColors.warning),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: context.text.bodyMedium)),
        ],
      ),
    );
  }
}
