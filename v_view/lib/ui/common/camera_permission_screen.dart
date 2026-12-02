import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../theme/app_theme.dart';
import '../../widgets/v_bot_mascot.dart';
import '../../widgets/v_view_button.dart';

class CameraPermissionScreen extends StatelessWidget {
  final VoidCallback onGranted;

  const CameraPermissionScreen({super.key, required this.onGranted});

  Future<void> _requestPermission(BuildContext context) async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      onGranted();
    } else if (status.isPermanentlyDenied) {
      if (context.mounted) _showSettingsDialog(context);
    }
  }

  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('카메라 권한 필요'),
        content: const Text(
          '시선 분석을 위해 카메라 권한이 필요합니다.\n설정에서 권한을 허용해주세요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('취소'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              Navigator.pop(dialogCtx);
              openAppSettings();
            },
            child: const Text('설정으로 이동'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const VBotMascot(size: 120, mood: VBotMood.attentive),
              const SizedBox(height: 24),
              Text('카메라 권한이 필요해요', style: context.text.headlineMedium),
              const SizedBox(height: 12),
              Text(
                '시선 분석을 위해 전면 카메라를 사용합니다.\n원본 영상은 기기에 저장되지 않아요.',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 32),
              VViewButton(
                label: '권한 허용하기',
                leadingIcon: Icons.videocam_rounded,
                onPressed: () => _requestPermission(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
