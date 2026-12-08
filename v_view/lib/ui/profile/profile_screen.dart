import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../domain/stats/practice_stats.dart';
import '../../state/auth/auth_provider.dart'
    show authStateProvider, authNotifierProvider;
import '../../state/history/history_provider.dart';
import '../../state/settings/settings_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';
import '../../widgets/keep_all_text.dart';
import '../../widgets/tappable.dart';
import '../../demo/demo_mode.dart';

const kAppVersion = '1.1.0';

/// 마이 탭 — 프로필, 연습 통계, 내 정보(아이디·가입일·이름 변경), 주간 목표,
/// 면접 설정, 데이터 관리, 개인정보 안내, 로그아웃·회원 탈퇴.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final items = ref.watch(historyProvider);
    final settings = ref.watch(settingsProvider);

    final name = user?.displayName ?? '면접러';
    final email = user?.email ?? '';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('마이'),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.page,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 프로필 ──
            VViewCard(
              radius: 24,
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primaryContainer, width: 2),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: VBotMascot(size: 48, showBody: false),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$name님',
                          style: context.text.headlineSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: context.text.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        VViewChip(
                          label: items.isEmpty ? '새싹 면접러' : _tierLabel(items.length),
                          icon: Icons.workspace_premium_rounded,
                          dense: true,
                          color: AppColors.primaryContainer.withValues(alpha: 0.15),
                          textColor: AppColors.onPrimaryContainer,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── 통계 ──
            VViewCard(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              child: Row(
                children: [
                  _Stat(label: '연습 횟수', value: '${items.length}회'),
                  _Divider(),
                  _Stat(label: '누적 시간', value: '${PracticeStats.totalMinutes(items)}분'),
                  _Divider(),
                  _Stat(label: '연속 일수', value: '${PracticeStats.streakDays(items)}일'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 내 정보 ──
            if (user != null) ...[
              const SectionHeader(title: '내 정보', icon: Icons.badge_outlined),
              const SizedBox(height: 10),
              VViewCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _AccountRow(
                      label: '이름',
                      value: user.name.trim().isEmpty ? '이름 없음' : user.name.trim(),
                      onEdit: () => showDialog(
                        context: context,
                        builder: (_) => _EditNameDialog(initial: user.name.trim()),
                      ),
                    ),
                    const Divider(indent: 20, endIndent: 20),
                    _AccountRow(label: '아이디 (이메일)', value: user.email),
                    const Divider(indent: 20, endIndent: 20),
                    _AccountRow(label: '가입일', value: DateFormat('yyyy.MM.dd').format(user.createdAt)),
                    const Divider(indent: 20, endIndent: 20),
                    _AccountRow(
                      label: '계정 종류',
                      value: kDemoMode ? '이 PC 계정' : '이메일 계정',
                      note: kDemoMode ? '가입 정보와 기록은 이 PC 브라우저에만 저장돼요.' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // ── 주간 목표 ──
            const SectionHeader(title: '주간 목표', icon: Icons.flag_rounded),
            const SizedBox(height: 10),
            VViewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('한 주에 몇 번 연습할까요?', style: context.text.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    '이번 주 ${PracticeStats.sessionsThisWeek(items)}회 완료 · 홈 화면 진행 링에 반영돼요.',
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: SettingsNotifier.weeklyGoalOptions.map((g) {
                      final selected = g == settings.weeklyGoal;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: g == SettingsNotifier.weeklyGoalOptions.last ? 0 : 8),
                          child: Tappable(
                            label: '주 $g회',
                            selected: selected,
                            onTap: () => ref.read(settingsProvider.notifier).setWeeklyGoal(g),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.primaryContainer
                                    : AppColors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Text(
                                '$g회',
                                style: context.text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: selected
                                      ? AppColors.onPrimaryContainer
                                      : AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 면접 설정 ──
            const SectionHeader(title: '면접 설정', icon: Icons.tune_rounded),
            const SizedBox(height: 10),
            VViewCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    value: settings.questionVoiceEnabled,
                    onChanged: ref.read(settingsProvider.notifier).setQuestionVoiceEnabled,
                    activeTrackColor: AppColors.primaryContainer,
                    secondary: const Icon(Icons.record_voice_over_rounded, color: AppColors.primary),
                    title: const Text('질문 읽어주기'),
                    subtitle: KeepAllText('면접관처럼 질문을 소리 내어 읽어줘요'),
                  ),
                  const Divider(indent: 20, endIndent: 20),
                  SwitchListTile(
                    value: settings.gazeAlertEnabled,
                    onChanged: ref.read(settingsProvider.notifier).setGazeAlertEnabled,
                    activeTrackColor: AppColors.primaryContainer,
                    secondary: const Icon(Icons.visibility_rounded, color: AppColors.primary),
                    title: const Text('시선 이탈 알림'),
                    subtitle: KeepAllText('3초 이상 화면을 보지 않으면 안내 문구와 진동으로 알려줘요'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 데이터 관리 ──
            const SectionHeader(title: '데이터 관리', icon: Icons.storage_rounded),
            const SizedBox(height: 10),
            VViewCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _MenuTile(
                    icon: Icons.delete_sweep_outlined,
                    title: '연습 기록 전체 삭제',
                    subtitle: items.isEmpty
                        ? '삭제할 기록이 없어요'
                        : '내 계정에 저장된 리포트 ${items.length}개를 삭제해요',
                    enabled: items.isNotEmpty,
                    onTap: () => _confirmDeleteAll(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 개인정보 안내 ──
            const SectionHeader(title: '개인정보 처리 안내', icon: Icons.shield_outlined),
            const SizedBox(height: 10),
            VViewCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  _Bullet('카메라 영상은 기기에서 실시간 시선 분석 후 즉시 폐기됩니다.'),
                  _Bullet('원본 영상·오디오·업로드 파일은 저장되지 않습니다.'),
                  _Bullet('저장 항목: 입력 텍스트, 시선 지표, 리포트 (기기 로컬만)'),
                  _Bullet(kDemoMode
                      ? '로컬 모드에서는 AI 대신 예시 응답을 써서 입력 내용이 외부로 전송되지 않습니다.'
                      : 'AI 질문/피드백 생성 시 입력 텍스트만 OpenAI API로 전송됩니다.'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── 앱 정보 ──
            const SectionHeader(title: '앱 정보', icon: Icons.info_outline_rounded),
            const SizedBox(height: 10),
            VViewCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: const [
                  _InfoTile(label: '버전', value: kAppVersion),
                  Divider(indent: 20, endIndent: 20),
                  _InfoTile(
                    label: 'AI 모델',
                    value: kDemoMode ? '예시 응답 (로컬 모드)' : 'OpenAI gpt-4o-mini',
                  ),
                  Divider(indent: 20, endIndent: 20),
                  _InfoTile(
                    label: '시선 분석',
                    value: kIsWeb ? 'MediaPipe (브라우저 안)' : 'Google ML Kit (on-device)',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            if (kDemoMode) ...[
              VViewBanner(
                icon: Icons.computer_rounded,
                child: KeepAllText(
                  '로컬 모드로 실행 중이에요. 계정과 기록은 이 PC 브라우저에만 저장되고, AI 대신 예시 응답을 보여드려요.',
                  style: context.text.bodySmall?.copyWith(color: AppColors.onSurface),
                ),
              ),
              const SizedBox(height: 16),
            ],
            VViewButton(
              label: '로그아웃',
              leadingIcon: Icons.logout_rounded,
              variant: VViewButtonVariant.outline,
              onPressed: () => _confirmSignOut(context, ref),
            ),
            if (user != null) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => _DeleteAccountDialog(uid: user.uid),
                  ),
                  style: TextButton.styleFrom(foregroundColor: AppColors.onSurfaceVariant),
                  child: const Text('회원 탈퇴'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _tierLabel(int count) {
    if (count >= 20) return '면접 마스터';
    if (count >= 10) return '꾸준한 면접러';
    if (count >= 3) return '성장하는 면접러';
    return '새싹 면접러';
  }

  void _confirmDeleteAll(BuildContext context, WidgetRef ref) {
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

  void _confirmSignOut(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('로그아웃'),
        content: const Text('로그아웃할까요? 내 기록은 그대로 남아 다시 로그인하면 볼 수 있어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('취소'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              Navigator.pop(dialogCtx);
              ref.read(authNotifierProvider.notifier).signOut();
            },
            child: const Text('로그아웃'),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: context.text.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: context.text.labelMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: AppColors.onSurfaceVariant,
          )),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 32, color: AppColors.surfaceContainerHigh);
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: enabled,
      leading: Icon(icon,
          color: enabled ? AppColors.secondary : AppColors.outlineVariant),
      title: Text(title),
      subtitle: KeepAllText(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.outlineVariant),
      onTap: enabled ? onTap : null,
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;
  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant)),
          const SizedBox(width: 16),
          // 값이 길면 오른쪽 정렬로 줄바꿈 (예: 'Google ML Kit (on-device)')
          Expanded(
            child: Text(value, textAlign: TextAlign.end, style: context.text.titleSmall),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final String text;
  const _Bullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(Icons.circle, size: 6, color: AppColors.primaryContainer),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KeepAllText(text,
                style: context.text.bodySmall?.copyWith(color: AppColors.onSurface)),
          ),
        ],
      ),
    );
  }
}

/// 내 정보 한 줄 — 이름표와 값, 바꿀 수 있으면 연필 버튼
class _AccountRow extends StatelessWidget {
  final String label;
  final String value;
  final String? note;
  final VoidCallback? onEdit;
  const _AccountRow({required this.label, required this.value, this.note, this.onEdit});

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: EdgeInsets.fromLTRB(20, 14, onEdit == null ? 20 : 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(value, textAlign: TextAlign.end, style: context.text.titleSmall),
              ),
              if (onEdit != null) ...[
                const SizedBox(width: 6),
                const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
              ],
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 6),
            KeepAllText(note!, style: context.text.bodySmall),
          ],
        ],
      ),
    );
    if (onEdit == null) return row;
    return Tappable(label: '$label 바꾸기', onTap: onEdit, child: row);
  }
}

class _EditNameDialog extends ConsumerStatefulWidget {
  final String initial;
  const _EditNameDialog({required this.initial});

  @override
  ConsumerState<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends ConsumerState<_EditNameDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _ctrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '이름을 입력해 주세요.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(authNotifierProvider.notifier).updateName(name);
      if (mounted) Navigator.pop(context);
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('이름 바꾸기'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _ctrl,
            autofocus: true,
            maxLength: 20,
            onSubmitted: (_) => _saving ? null : _save(),
            decoration: const InputDecoration(
              hintText: '홍길동',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
            ),
          ),
          if (_error != null)
            Text(_error!, style: context.text.bodySmall?.copyWith(color: AppColors.error)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('저장'),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends ConsumerStatefulWidget {
  final String uid;
  const _DeleteAccountDialog({required this.uid});

  @override
  ConsumerState<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<_DeleteAccountDialog> {
  final _ctrl = TextEditingController();
  bool _deleting = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_ctrl.text.isEmpty) {
      setState(() => _error = '비밀번호를 입력해 주세요.');
      return;
    }
    setState(() {
      _deleting = true;
      _error = null;
    });
    final nav = Navigator.of(context);
    try {
      await ref.read(authNotifierProvider.notifier).deleteAccount(widget.uid, _ctrl.text);
      // 계정이 없어지면 앱 루트가 로그인 화면으로 바꾼다
      if (nav.canPop()) nav.pop();
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _deleting = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('회원 탈퇴'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KeepAllText(
            '계정과 이 기기에 저장된 내 연습 기록·리포트가 모두 삭제되고 되돌릴 수 없어요. '
            '계속하려면 비밀번호를 입력해 주세요.',
            style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _deleting ? null : _delete(),
            decoration: const InputDecoration(
              hintText: '비밀번호',
              prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: context.text.bodySmall?.copyWith(color: AppColors.error)),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _deleting ? null : () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.secondaryContainer,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 44),
          ),
          onPressed: _deleting ? null : _delete,
          child: _deleting
              ? const SizedBox(
                  width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('탈퇴하기'),
        ),
      ],
    );
  }
}
