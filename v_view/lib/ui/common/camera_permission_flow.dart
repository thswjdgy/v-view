import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../theme/app_theme.dart';
import '../../widgets/keep_all_text.dart';

/// 면접 화면에 들어가기 전에 카메라 권한을 확인한다 (명세 6.1).
///
/// - 허용됨 → true
/// - 아직 안 물어봄/한 번 거부 → OS 권한 요청 → 허용되면 true
/// - 거부/영구 거부 → 안내 다이얼로그: 설정 열기 / 시선 분석 없이 진행 / 취소
///
/// true 면 면접을 시작해도 된다 (카메라 없이 진행을 고른 경우 포함).
Future<bool> ensureCameraPermission(BuildContext context) async {
  if (kIsWeb) return true;

  PermissionStatus status;
  try {
    status = await Permission.camera.status;
    if (status.isGranted || status.isLimited) return true;
    if (!status.isPermanentlyDenied && !status.isRestricted) {
      status = await Permission.camera.request();
      if (status.isGranted || status.isLimited) return true;
    }
  } catch (_) {
    // 권한 플러그인을 쓸 수 없는 환경 — 면접 화면이 카메라 오류를 따로 안내한다
    return true;
  }
  if (!context.mounted) return false;

  final choice = await showDialog<_PermissionChoice>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: const Text('카메라 권한이 없어요'),
      content: KeepAllText(
        ('시선 분석에는 전면 카메라가 필요해요. 영상은 저장되지 않고 기기에서 바로 분석 후 폐기돼요.\n\n'
                '지금은 시선 분석 없이 답변 연습만 할 수도 있어요.')
            ,
        style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
      ),
      actionsOverflowDirection: VerticalDirection.up,
      actionsOverflowButtonSpacing: 4,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, _PermissionChoice.cancel),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, _PermissionChoice.withoutCamera),
          child: const Text('시선 분석 없이 진행'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(dialogCtx, _PermissionChoice.openSettings),
          child: const Text('설정 열기'),
        ),
      ],
    ),
  );

  switch (choice) {
    case _PermissionChoice.withoutCamera:
      return true;
    case _PermissionChoice.openSettings:
      await openAppSettings();
      return false;
    case _PermissionChoice.cancel || null:
      return false;
  }
}

enum _PermissionChoice { openSettings, withoutCamera, cancel }
