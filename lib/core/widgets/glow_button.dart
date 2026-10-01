import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Primary call to action: violet gradient, soft glow, a periodic shimmer
/// sweep, and a tactile press-in.
class GlowButton extends StatefulWidget {
  const GlowButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.glow = true,
  });

  final String label;
  final IconData icon;

  /// Soft violet glow beneath the button. Off for flat screens.
  final bool glow;

  /// Null disables the button.
  final VoidCallback? onPressed;

  @override
  State<GlowButton> createState() => _GlowButtonState();
}

class _GlowButtonState extends State<GlowButton>
    with SingleTickerProviderStateMixin {
  late final _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3400),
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
    final radius = BorderRadius.circular(AppRadius.lg);
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: Colors.white,
      fontSize: 16.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.2,
    );

    final onPressed = widget.onPressed;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        // The whole button is the target, not just its label.
        behavior: HitTestBehavior.opaque,
        onTapDown: onPressed == null ? null : (_) => _setPressed(true),
        onTapUp: onPressed == null ? null : (_) => _setPressed(false),
        onTapCancel: onPressed == null ? null : () => _setPressed(false),
        onTap: onPressed == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onPressed();
              },
        child: AnimatedOpacity(
          opacity: onPressed == null ? 0.5 : 1,
          duration: const Duration(milliseconds: 200),
          child: AnimatedScale(
            scale: _pressed ? 0.97 : 1,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 60,
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: AppColors.accentGradient,
                boxShadow: widget.glow
                    ? [
                        BoxShadow(
                          color: AppColors.accent.withValues(
                            alpha: _pressed ? 0.3 : 0.55,
                          ),
                          blurRadius: _pressed ? 18 : 32,
                          spreadRadius: -6,
                          offset: const Offset(0, 12),
                        ),
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Glassy highlight along the top edge.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.22),
                            Colors.white.withValues(alpha: 0),
                          ],
                          stops: const [0, 0.55],
                        ),
                      ),
                    ),
                    CustomPaint(painter: _ShimmerPainter(_shimmer)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(widget.label, style: labelStyle),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Icon(widget.icon, color: Colors.white, size: 20),
                      ],
                    ),
                  ],
                ),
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
  _ShimmerPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  static const _sweepPortion = 0.4;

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
          [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.3),
            Colors.white.withValues(alpha: 0),
          ],
          [0, 0.5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_ShimmerPainter oldDelegate) => false;
}
