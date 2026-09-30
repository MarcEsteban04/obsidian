import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/ambient_background.dart';
import '../../../../core/widgets/obsidian_mark.dart';

/// Shared frame for PIN screens: optional back button, brand mark, title,
/// a status message that animates between states, and the keypad below.
class PinScreenLayout extends StatelessWidget {
  const PinScreenLayout({
    super.key,
    required this.title,
    required this.message,
    required this.child,
    this.isError = false,
    this.onBack,
  });

  final String title;
  final String message;
  final bool isError;
  final VoidCallback? onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: onBack == null
                      ? null
                      : IconButton(
                          onPressed: onBack,
                          tooltip: 'Back',
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                ),
              ),
              const Spacer(),
              const ObsidianMark(size: 56),
              const SizedBox(height: AppSpacing.xl),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: Text(
                  title,
                  key: ValueKey(title),
                  style: text.headlineSmall,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    message,
                    key: ValueKey(message),
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: isError
                          ? AppColors.danger
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              child,
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
