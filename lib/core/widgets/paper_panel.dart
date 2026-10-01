import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Solid card used for sheets and grouped content. [inverted] gives the
/// black variant used for hero panels.
class PaperPanel extends StatelessWidget {
  const PaperPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.radius = 32,
    this.inverted = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: inverted ? AppColors.ink : AppColors.background,
        border: inverted ? null : Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
