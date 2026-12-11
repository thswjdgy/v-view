import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 라벨(Label-Bold)을 입력창 위에 두는 디자인 시스템 입력 필드.
/// designex/DESIGN.md "Input Fields": 16px 패딩, 16px 모서리, 포커스 시 민트-틸 테두리.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.initialValue,
    this.onChanged,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.textInputAction,
    this.labelIcon,
    this.helper,
    this.autofillHints,
    this.onSubmitted,
  }) : assert(controller == null || initialValue == null,
            'controller 와 initialValue 는 동시에 줄 수 없습니다');

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final bool obscureText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputAction? textInputAction;
  final IconData? labelIcon;
  final String? helper;
  final Iterable<String>? autofillHints;

  /// 키보드의 완료/다음 버튼을 눌렀을 때
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (labelIcon != null) ...[
              Icon(labelIcon, size: 18, color: AppColors.onSurface),
              const SizedBox(width: 6),
            ],
            Text(label, style: context.text.titleLarge),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          onChanged: onChanged,
          maxLines: obscureText ? 1 : maxLines,
          maxLength: maxLength,
          keyboardType: keyboardType,
          obscureText: obscureText,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          onFieldSubmitted: onSubmitted,
          style: context.text.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20),
            suffixIcon: suffixIcon,
            helperText: helper,
            counterStyle: context.text.labelSmall,
          ),
        ),
      ],
    );
  }
}
