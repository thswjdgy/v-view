import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../state/settings/settings_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  static const _slides = [
    _SlideData(
      mood: VBotMood.thinking,
      ringColor: Color(0xFFE0FBF5),
      title: 'AI가 자기소개서로\n맞춤 면접 질문을 만들어줘요',
      body: '자기소개서를 붙여넣거나 파일로 올리면\n직무·인성·대학입시 유형에 딱 맞는\n예상 질문을 AI가 자동으로 생성해줘요.',
    ),
    _SlideData(
      mood: VBotMood.attentive,
      ringColor: Color(0xFFE8F0FF),
      title: '카메라로 시선을 분석해\n점수를 알려줘요',
      body: '면접 중 카메라가 시선을 실시간 감지해요.\n영상은 저장되지 않고, 응시율 점수만\n결과에 반영됩니다.',
    ),
    _SlideData(
      mood: VBotMood.cheering,
      ringColor: Color(0xFFFFECEC),
      title: 'AI가 최종 피드백을\n정리해줘요',
      body: '면접이 끝나면 답변·시선·개선 포인트를\nAI가 한눈에 정리해줘요.\n다음 면접은 더 잘 할 수 있어요!',
    ),
  ];

  void _next() {
    if (_page < _slides.length - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      _finish();
    }
  }

  void _finish() => ref.read(onboardingSeenProvider.notifier).markSeen();

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, top: 4),
                child: TextButton(
                  onPressed: _finish,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.onSurfaceVariant,
                  ),
                  child: const Text('건너뛰기'),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _SlidePage(data: _slides[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primaryContainer
                          : AppColors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: VViewButton(
                label: isLast ? '시작하기' : '다음',
                icon: Icon(
                  isLast
                      ? Icons.rocket_launch_rounded
                      : Icons.arrow_forward_rounded,
                ),
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlidePage extends StatelessWidget {
  final _SlideData data;
  const _SlidePage({required this.data});

  @override
  Widget build(BuildContext context) {
    // 작은 화면에서는 일러스트를 줄여 제목·설명이 넘치지 않게 한다.
    return LayoutBuilder(
      builder: (context, constraints) {
        final art = (constraints.maxHeight * 0.42).clamp(140.0, 240.0);
        // 글꼴 배율이 커서 그래도 넘치면 세로로 스크롤된다.
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: art,
                  height: art,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: art,
                        height: art,
                        decoration: BoxDecoration(
                          color: data.ringColor.withValues(alpha: 0.5),
                          shape: BoxShape.circle,
                        ),
                      ),
                      Container(
                        width: art * 0.8,
                        height: art * 0.8,
                        decoration: BoxDecoration(
                          color: data.ringColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      VBotMascot(
                        size: art * 0.58,
                        mood: data.mood,
                        animate: true,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: art < 200 ? 24 : 40),
                Text(
                  data.title,
                  textAlign: TextAlign.center,
                  style: context.text.headlineLarge,
                ),
                const SizedBox(height: 16),
                Text(
                  data.body,
                  textAlign: TextAlign.center,
                  style: context.text.bodyMedium?.copyWith(
                    color: AppColors.onSurfaceVariant,
                    height: 1.65,
                  ),
                ),
                // 하단 여백으로 내용을 화면 중앙보다 살짝 위에 둔다
                SizedBox(height: art < 200 ? 16 : 48),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SlideData {
  final VBotMood mood;
  final Color ringColor;
  final String title;
  final String body;

  const _SlideData({
    required this.mood,
    required this.ringColor,
    required this.title,
    required this.body,
  });
}
