import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';
import '../../widgets/keep_all_text.dart';

class ErrorDisplay extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  /// 재시도 외의 대안 (예: 기본 질문으로 연습하기)
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const ErrorDisplay({
    super.key,
    required this.message,
    this.onRetry,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const VBotMascot(size: 96, mood: VBotMood.thinking),
            const SizedBox(height: 16),
            Text('앗, 문제가 생겼어요', style: context.text.headlineSmall),
            const SizedBox(height: 8),
            KeepAllText(
              message,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              VViewButton(
                label: '다시 시도',
                leadingIcon: Icons.refresh_rounded,
                expanded: false,
                height: 48,
                fontSize: 15,
                onPressed: onRetry,
              ),
            ],
            if (secondaryLabel != null && onSecondary != null) ...[
              const SizedBox(height: 10),
              VViewButton(
                label: secondaryLabel!,
                leadingIcon: Icons.menu_book_rounded,
                variant: VViewButtonVariant.outline,
                expanded: false,
                height: 48,
                fontSize: 15,
                onPressed: onSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
