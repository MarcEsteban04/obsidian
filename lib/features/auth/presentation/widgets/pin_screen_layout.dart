import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/aurora_background.dart';
import '../../../../core/widgets/glass_icon_button.dart';
import '../../../../core/widgets/guardian_avatar.dart';

/// Shared frame for PIN screens: aurora backdrop, glass top bar with an
/// optional back button and step indicator, the Guardian, title, an
/// animated status line, and the keypad below.
class PinScreenLayout extends StatelessWidget {
  const PinScreenLayout({
    super.key,
    required this.title,
    required this.message,
    required this.child,
    this.isError = false,
    this.errorTick = 0,
    this.onBack,
    this.progress,
    this.footer,
  });

  final String title;
  final String message;
  final bool isError;

  /// Bump to make the Guardian shake its head.
  final int errorTick;
  final VoidCallback? onBack;

  /// Optional step indicator shown in the top bar.
  final Widget? progress;
  final Widget? footer;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AuroraBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Column(
              children: [
                SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 46,
                        child: onBack == null
                            ? null
                            : GlassIconButton(
                                icon: Icons.arrow_back_rounded,
                                tooltip: 'Back',
                                onPressed: onBack!,
                              ),
                      ),
                      Expanded(child: Center(child: progress)),
                      const SizedBox(width: 46),
                    ],
                  ),
                ),
                const Spacer(),
                GuardianAvatar(size: 128, wiggleTrigger: errorTick),
                const SizedBox(height: AppSpacing.lg),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: _riseIn,
                  child: Text(
                    title,
                    key: ValueKey(title),
                    textAlign: TextAlign.center,
                    style: text.headlineMedium?.copyWith(fontSize: 28),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: _riseIn,
                  child: Text(
                    message,
                    key: ValueKey(message),
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(
                      color: isError
                          ? AppColors.danger
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl + 4),
                child,
                const Spacer(),
                ?footer,
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _riseIn(Widget child, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(0, 0.3), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}
