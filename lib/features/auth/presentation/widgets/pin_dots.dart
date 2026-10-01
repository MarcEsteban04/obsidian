import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Glass capsule of PIN slots. Entered digits become glowing gems; the
/// gems ripple while the PIN is being checked and turn red on rejection.
class PinDots extends StatefulWidget {
  const PinDots({
    super.key,
    required this.length,
    required this.filled,
    this.error = false,
    this.busy = false,
  });

  final int length;
  final int filled;
  final bool error;
  final bool busy;

  @override
  State<PinDots> createState() => _PinDotsState();
}

class _PinDotsState extends State<PinDots> with SingleTickerProviderStateMixin {
  late final _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didUpdateWidget(PinDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.busy && !_ripple.isAnimating) {
      _ripple.repeat();
    } else if (!widget.busy && _ripple.isAnimating) {
      _ripple
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typing = widget.filled > 0;
    final edge = widget.error
        ? AppColors.danger.withValues(alpha: 0.6)
        : typing
        ? AppColors.accent.withValues(alpha: 0.4)
        : Colors.white.withValues(alpha: 0.08);
    final glow = widget.error
        ? AppColors.danger.withValues(alpha: 0.28)
        : AppColors.accent.withValues(alpha: typing ? 0.2 : 0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white.withValues(alpha: 0.035),
        border: Border.all(color: edge),
        boxShadow: [BoxShadow(color: glow, blurRadius: 28)],
      ),
      child: AnimatedBuilder(
        animation: _ripple,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _Slot(
                  active: i < widget.filled || widget.error,
                  error: widget.error,
                  // Wave travelling left to right across the gems.
                  pulse: widget.busy
                      ? (math.sin(
                                  (_ripple.value - i / widget.length) *
                                      2 *
                                      math.pi,
                                ) +
                                1) /
                            2
                      : 1,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.active, required this.error, required this.pulse});

  final bool active;
  final bool error;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    final color = error ? AppColors.danger : AppColors.accent;
    return SizedBox.square(
      dimension: 16,
      child: Center(
        child: AnimatedScale(
          scale: active ? 1 : 0.7,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: active
                  ? (error
                        ? const LinearGradient(
                            colors: [Color(0xFFFF8A98), AppColors.danger],
                          )
                        : AppColors.accentGradient)
                  : null,
              border: active
                  ? null
                  : Border.all(
                      color: AppColors.textMuted.withValues(alpha: 0.8),
                      width: 1.5,
                    ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.35 + 0.35 * pulse),
                        blurRadius: 8 + 8 * pulse,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
