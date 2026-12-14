import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/document/document_text_extractor.dart';
import '../../domain/session_setup/job_catalog.dart';
import '../../domain/session_setup/session_input.dart';
import '../../state/gaze/gaze_provider.dart';
import '../../state/interview/interview_provider.dart';
import '../../state/session_setup/session_setup_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/labeled_field.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/v_view_card.dart';
import 'session_confirm_screen.dart';
import '../../widgets/keep_all_text.dart';
import '../../widgets/tappable.dart';

/// 세션 설정 — designex/stitch_v_view_ai_interview_coach/screen.png (자기소개서 입력)
/// 새 면접 연습을 시작한다 — 이전 입력(자소서·직무)/질문/시선 데이터를 비우고 (기록은 유지)
/// 면접 준비 화면을 연다. [fromRoot] 면 쌓인 화면을 모두 닫고 첫 화면 위에서 연다.
///
/// 초기화는 반드시 버튼을 누른 시점에 한다. 새 화면의 initState 에서 하면
/// 아직 사라지는 중인 이전 화면이 시선 상태를 보고 있어
/// "Tried to modify a provider while the widget tree was building" 오류가 난다.
/// 반환값은 면접 준비 화면이 닫힐 때(연습을 마치고 돌아오거나 그만둘 때) 끝난다.
Future<void> startNewSession(BuildContext context, {bool fromRoot = false}) {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(sessionInputProvider.notifier).reset();
  container.read(interviewProvider.notifier).reset();
  container.read(gazeProvider.notifier).reset();

  final nav = Navigator.of(context);
  if (fromRoot) nav.popUntil((r) => r.isFirst);
  return nav.push(MaterialPageRoute(builder: (_) => const SessionSetupScreen()));
}

class SessionSetupScreen extends ConsumerStatefulWidget {
  const SessionSetupScreen({super.key});

  @override
  ConsumerState<SessionSetupScreen> createState() =>
      _SessionSetupScreenState();
}

class _SessionSetupScreenState extends ConsumerState<SessionSetupScreen> {
  final _introCtrl = TextEditingController();
  final _positionCtrl = TextEditingController();

  @override
  void dispose() {
    _introCtrl.dispose();
    _positionCtrl.dispose();
    super.dispose();
  }

  void _applyExtractedText(String text) {
    _introCtrl.text = text;
    _introCtrl.selection = TextSelection.collapsed(offset: text.length);
    ref.read(sessionInputProvider.notifier).setSelfIntroduction(text);
  }

  @override
  Widget build(BuildContext context) {
    final input = ref.watch(sessionInputProvider);
    final notifier = ref.read(sessionInputProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('면접 준비'),
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.pageAboveBar,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('자기소개서 입력', style: context.text.displaySmall),
            const SizedBox(height: 12),
            VViewBanner(
              icon: Icons.lightbulb_outline_rounded,
              child: RichText(
                text: TextSpan(
                  style: context.text.bodyMedium,
                  children: const [
                    TextSpan(text: '자기소개서를 입력하면 V-Bot이 분석하여\n'),
                    TextSpan(
                      text: '맞춤형 면접 질문',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    TextSpan(text: '을 만들어드려요!'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            _UploadCard(onExtracted: _applyExtractedText),
            const SizedBox(height: 20),
            const _OrDivider(),
            const SizedBox(height: 20),
            LabeledField(
              label: '직접 입력',
              labelIcon: Icons.edit_note_rounded,
              hint: '이곳에 자기소개서 내용을 붙여넣으세요...\n(핵심 경험 요약만 적어도 좋아요)',
              controller: _introCtrl,
              onChanged: notifier.setSelfIntroduction,
              maxLines: 7,
              maxLength: DocumentTextExtractor.maxChars,
            ),
            const SizedBox(height: 24),
            Text('면접 유형', style: context.text.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: InterviewType.values.map((t) {
                final label = t.label;
                final icon = switch (t) {
                  InterviewType.job => Icons.work_rounded,
                  InterviewType.personality => Icons.emoji_people_rounded,
                  InterviewType.university => Icons.school_rounded,
                };
                return VViewChip(
                  label: label,
                  icon: icon,
                  selected: input.type == t,
                  onTap: () => notifier.setType(t),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            _TypeGuide(type: input.type),
            const SizedBox(height: 20),
            LabeledField(
              label: input.type == InterviewType.university ? '지원 전공' : '지원 직무',
              hint: input.type == InterviewType.university
                  ? '예) 컴퓨터공학과'
                  : '예) 간호사, 마케터, 공무원, 백엔드 개발자',
              controller: _positionCtrl,
              onChanged: notifier.setPosition,
              textInputAction: TextInputAction.next,
            ),
            // 입력 중인 직무·전공 추천 (탭하면 채워짐)
            _Suggestions(
              items: JobCatalog.suggest(
                input.position,
                university: input.type == InterviewType.university,
              ),
              onPick: (v) {
                _positionCtrl.text = v;
                _positionCtrl.selection = TextSelection.collapsed(offset: v.length);
                notifier.setPosition(v);
              },
            ),
            const SizedBox(height: 16),
            LabeledField(
              label: input.type == InterviewType.university ? '지원 학교' : '지원 회사',
              hint: input.type == InterviewType.university ? '예) 서울대학교' : '예) 카카오',
              initialValue: input.company,
              onChanged: notifier.setCompany,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 24),
            _StylePicker(
              selected: input.style,
              onChanged: (s) => notifier.update(input.copyWith(style: s)),
            ),
            const SizedBox(height: 24),
            _SegmentRow(
              label: '질문 수',
              options: const [3, 5, 7],
              selected: input.questionCount,
              labelBuilder: (v) => '$v개',
              onChanged: notifier.setQuestionCount,
            ),
            const SizedBox(height: 16),
            _SegmentRow(
              label: '질문당 답변 시간',
              options: const [1, 2, 3],
              selected: input.timerMinutes,
              labelBuilder: (v) => '$v분',
              onChanged: notifier.setTimerMinutes,
            ),
            const SizedBox(height: 20),
            VViewBanner(
              icon: Icons.shield_outlined,
              child: KeepAllText(
                '원본 영상·오디오·파일은 저장되지 않아요. 입력 텍스트와 시선 지표만 기기에 저장됩니다.',
                style: context.text.bodySmall?.copyWith(color: AppColors.onSurface),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: AppSpacing.bottomBar,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 버튼이 왜 비활성인지 알려준다
            if (!notifier.isValid) ...[
              Text(
                '입력이 필요해요: ${_missingFields(input).join(' · ')}',
                textAlign: TextAlign.center,
                style: context.text.bodySmall,
              ),
              const SizedBox(height: 8),
            ],
            VViewButton(
              label: 'AI 면접 질문 생성하기',
              leadingIcon: Icons.auto_awesome_rounded,
              onPressed: notifier.isValid
                  ? () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SessionConfirmScreen()),
                      )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// 직무·전공 자동완성 추천 칩
class _Suggestions extends StatelessWidget {
  final List<String> items;
  final ValueChanged<String> onPick;
  const _Suggestions({required this.items, required this.onPick});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final s in items)
            VViewChip(label: s, icon: Icons.add_rounded, dense: true, onTap: () => onPick(s)),
        ],
      ),
    );
  }
}

/// 면접관 스타일 선택 (질문·꼬리 질문·피드백 말투가 달라진다)
class _StylePicker extends StatelessWidget {
  final InterviewerStyle selected;
  final ValueChanged<InterviewerStyle> onChanged;
  const _StylePicker({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('면접관 스타일', style: context.text.titleLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in InterviewerStyle.values)
              VViewChip(
                label: s.label,
                selected: s == selected,
                onTap: () => onChanged(s),
              ),
          ],
        ),
        const SizedBox(height: 8),
        KeepAllText(selected.guide, style: context.text.bodySmall),
      ],
    );
  }
}

/// 선택한 면접 유형의 질문 성격과 예시
class _TypeGuide extends StatelessWidget {
  final InterviewType type;
  const _TypeGuide({required this.type});

  @override
  Widget build(BuildContext context) {
    final (desc, example) = switch (type) {
      InterviewType.job => (
          '직무 역량·프로젝트 경험·기술 이해도를 확인하는 질문이 나와요.',
          '가장 어려웠던 기술적 문제를 어떻게 해결했나요?',
        ),
      InterviewType.personality => (
          '가치관·협업 방식·갈등 해결 등 태도를 확인하는 질문이 나와요.',
          '팀원과 의견이 달랐던 경험과 해결 과정을 말씀해 주세요.',
        ),
      InterviewType.university => (
          '지원 동기·전공 적합성·학업 계획을 확인하는 질문이 나와요.',
          '우리 학과에 지원한 이유와 입학 후 계획은 무엇인가요?',
        ),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Container(
        key: ValueKey(type),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KeepAllText(desc, style: context.text.bodyMedium),
            const SizedBox(height: 6),
            KeepAllText('예) "$example"', style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// 아직 비어 있는 필수 입력 항목 이름
List<String> _missingFields(SessionInput input) {
  final isUniv = input.type == InterviewType.university;
  return [
    if (input.selfIntroduction.trim().isEmpty) '자기소개서',
    if (input.position.trim().isEmpty) isUniv ? '지원 전공' : '지원 직무',
    if (input.company.trim().isEmpty) isUniv ? '지원 학교' : '지원 회사',
  ];
}

// ── 파일 업로드 카드 ───────────────────────────────────────────────────────

enum _UploadPhase { idle, loading, done, error }

class _UploadCard extends StatefulWidget {
  final ValueChanged<String> onExtracted;
  const _UploadCard({required this.onExtracted});

  @override
  State<_UploadCard> createState() => _UploadCardState();
}

class _UploadCardState extends State<_UploadCard> {
  _UploadPhase _phase = _UploadPhase.idle;
  String? _fileName;
  int _chars = 0;
  String? _error;

  Future<void> _pick() async {
    setState(() {
      _phase = _UploadPhase.loading;
      _error = null;
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: DocumentTextExtractor.supportedExtensions,
        dialogTitle: '자기소개서 파일 선택',
      );
      if (file == null) {
        if (mounted) setState(() => _phase = _fileName == null ? _UploadPhase.idle : _UploadPhase.done);
        return;
      }
      final bytes = await file.readAsBytes();
      final ext = file.extension ?? '';
      final text = await compute(_extractText, (bytes, ext));
      if (!mounted) return;
      setState(() {
        _phase = _UploadPhase.done;
        _fileName = file.name;
        _chars = text.length;
      });
      widget.onExtracted(text);
    } on DocumentParseException catch (e) {
      if (mounted) {
        setState(() {
          _phase = _UploadPhase.error;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _phase = _UploadPhase.error;
          _error = '파일을 읽는 중 문제가 생겼어요. 다른 파일을 선택하거나 직접 입력해 주세요.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _phase == _UploadPhase.done;
    return Tappable(
      label: '자기소개서 파일 업로드 (PDF, Word, TXT)',
      onTap: _phase == _UploadPhase.loading ? null : _pick,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: done ? AppColors.primaryContainer : AppColors.outlineVariant,
          radius: 20,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
          decoration: BoxDecoration(
            color: done
                ? AppColors.primaryContainer.withValues(alpha: 0.06)
                : AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: switch (_phase) {
              _UploadPhase.loading => Column(
                  key: const ValueKey('loading'),
                  children: [
                    const SizedBox(
                      width: 44,
                      height: 44,
                      child: CircularProgressIndicator(
                          color: AppColors.primaryContainer, strokeWidth: 3),
                    ),
                    const SizedBox(height: 16),
                    Text('문서에서 텍스트를 읽는 중...', style: context.text.titleSmall),
                  ],
                ),
              _UploadPhase.done => Column(
                  key: const ValueKey('done'),
                  children: [
                    _IconBubble(
                      icon: Icons.task_alt_rounded,
                      color: AppColors.primaryContainer,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _fileName ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$_chars자 불러왔어요 · 아래에서 내용을 확인/수정하세요',
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Text('다른 파일 선택', style: _linkStyle(context)),
                  ],
                ),
              _UploadPhase.error => Column(
                  key: const ValueKey('error'),
                  children: [
                    _IconBubble(icon: Icons.error_outline_rounded, color: AppColors.error),
                    const SizedBox(height: 12),
                    Text(
                      _error ?? '',
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall?.copyWith(color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Text('다시 선택하기', style: _linkStyle(context)),
                  ],
                ),
              _UploadPhase.idle => Column(
                  key: const ValueKey('idle'),
                  children: [
                    const _IconBubble(
                      icon: Icons.cloud_upload_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 14),
                    Text('자기소개서 파일 업로드', style: context.text.titleLarge),
                    const SizedBox(height: 4),
                    Text('(PDF, Word, TXT 형식 지원)', style: context.text.bodySmall),
                  ],
                ),
            },
          ),
        ),
      ),
    );
  }
}

TextStyle? _linkStyle(BuildContext context) => context.text.bodySmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.primary,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.primary,
    );

/// 격리 isolate 에서 실행 — PDF 파싱이 UI 프레임을 막지 않도록.
String _extractText((Uint8List, String) args) =>
    DocumentTextExtractor.extract(bytes: args.$1, extension: args.$2);

class _IconBubble extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconBubble({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLow,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 30, color: color),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  const _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
        Radius.circular(radius),
      ));
    const dash = 8.0;
    const gap = 6.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '또는',
            style: context.text.bodySmall?.copyWith(color: AppColors.outline),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class _SegmentRow<T> extends StatelessWidget {
  final String label;
  final List<T> options;
  final T selected;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onChanged;

  const _SegmentRow({
    required this.label,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.titleLarge),
        const SizedBox(height: 10),
        Row(
          children: options.map((opt) {
            final isSelected = opt == selected;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: opt == options.last ? 0 : 8),
                child: Tappable(
                  selected: isSelected,
                  onTap: () => onChanged(opt),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primaryContainer.withValues(alpha: 0.15)
                          : AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primaryContainer
                            : AppColors.outlineVariant,
                        width: 2,
                      ),
                    ),
                    child: Text(
                      labelBuilder(opt),
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? AppColors.onPrimaryContainer
                            : AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
