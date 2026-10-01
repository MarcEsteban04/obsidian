import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The main call to action: solid ink with a soft light sweep, and a
/// tactile press-in. [inverted] makes it white, for use on ink surfaces.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.inverted = false,
  });

  final String label;
  final IconData icon;

  /// Null disables the button.
  final VoidCallback? onPressed;

  /// White button with ink text, for black cards and panels.
  final bool inverted;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton>
    with SingleTickerProviderStateMixin {
  late final _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );
  bool _pressed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmer.stop();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  void _setPressed(bool value) => setState(() => _pressed = value);

  @override
  Widget build(BuildContext context) {
    final onPressed = widget.onPressed;
    final enabled = onPressed != null;
    final inverted = widget.inverted;
    final foreground = inverted ? AppColors.ink : AppColors.onInk;
    final radius = BorderRadius.circular(AppRadius.lg);

    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: foreground,
      fontSize: 16.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.1,
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        // The whole button is the target, not just its label.
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        onTap: enabled
            ? () {
                HapticFeedback.mediumImpact();
                onPressed();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.975 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 60,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: !enabled
                  ? (inverted
                        ? Colors.white.withValues(alpha: 0.3)
                        : AppColors.surfaceHighlight)
                  : inverted
                  ? Colors.white
                  : null,
              gradient: enabled && !inverted ? AppColors.inkGradient : null,
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (enabled)
                    CustomPaint(
                      painter: _ShimmerPainter(
                        _shimmer,
                        inverted
                            ? AppColors.ink.withValues(alpha: 0.06)
                            : Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        widget.label,
                        style: enabled
                            ? labelStyle
                            : labelStyle?.copyWith(
                                color: inverted
                                    ? AppColors.onInkMuted
                                    : AppColors.textMuted,
                              ),
                      ),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Icon(
                        widget.icon,
                        size: 20,
                        color: enabled
                            ? foreground
                            : (inverted
                                  ? AppColors.onInkMuted
                                  : AppColors.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A diagonal band of light that crosses the button early in each cycle,
/// then rests.
class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  static const _sweepPortion = 0.35;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = animation.value / _sweepPortion;
    if (progress >= 1) return;

    final eased = Curves.easeInOut.transform(progress);
    final x = ui.lerpDouble(-0.3, 1.3, eased)! * size.width;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x - 50, 0),
          Offset(x + 30, size.height),
          [color.withValues(alpha: 0), color, color.withValues(alpha: 0)],
          [0, 0.5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_ShimmerPainter oldDelegate) => false;
}
