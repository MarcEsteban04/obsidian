import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/widgets/circle_icon_button.dart';
import 'face_scan_frame.dart';

/// Layout shared by enrollment and unlock: close button, the camera
/// circle, a title and hint that cross-fade as they change, and an
/// optional action at the bottom.
class FaceScanScaffold extends StatelessWidget {
  const FaceScanScaffold({
    super.key,
    required this.camera,
    required this.title,
    required this.message,
    this.progress,
    this.tone = FaceScanTone.scanning,
    this.footer,
    this.onClose,
  });

  final CameraController? camera;
  final String title;
  final String message;
  final double? progress;
  final FaceScanTone tone;
  final Widget? footer;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: CircleIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    onPressed: onClose ?? () => Navigator.pop(context),
                  ),
                ),
                const Spacer(),
                FaceScanFrame(camera: camera, progress: progress, tone: tone),
                const SizedBox(height: AppSpacing.xxl),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Column(
                    key: ValueKey('$title|$message'),
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium?.copyWith(fontSize: 26),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(height: 56, child: footer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
