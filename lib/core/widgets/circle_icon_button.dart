import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Round icon button for top bars: light grey on paper, or translucent
/// white when [onDark] (photo viewer, ink panels).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 46,
    this.onDark = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onDark
            ? Colors.white.withValues(alpha: 0.14)
            : AppColors.surface,
        shape: CircleBorder(
          side: BorderSide(
            color: onDark
                ? Colors.white.withValues(alpha: 0.16)
                : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onPressed();
          },
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              icon,
              size: 21,
              color: onDark ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
