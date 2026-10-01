import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Capsule of PIN slots. Entered digits fill with ink; while the PIN is
/// being checked a wave rolls across them, and they turn red on rejection.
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
  late final _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didUpdateWidget(PinDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.busy && !_wave.isAnimating) {
      _wave.repeat();
    } else if (!widget.busy && _wave.isAnimating) {
      _wave
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final edge = widget.error
        ? AppColors.danger
        : widget.filled > 0
        ? AppColors.ink
        : AppColors.border;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100),
        color: AppColors.background,
        border: Border.all(color: edge, width: 1.5),
      ),
      child: AnimatedBuilder(
        animation: _wave,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _Slot(
                  active: i < widget.filled || widget.error,
                  error: widget.error,
                  // A bump travelling left to right while checking.
                  lift: widget.busy
                      ? math.max(
                          0,
                          math.sin(
                            (_wave.value - i / widget.length) * 2 * math.pi,
                          ),
                        )
                      : 0,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.active, required this.error, required this.lift});

  final bool active;
  final bool error;
  final double lift;

  @override
  Widget build(BuildContext context) {
    final color = error ? AppColors.danger : AppColors.ink;
    return SizedBox.square(
      dimension: 16,
      child: Center(
        child: Transform.translate(
          offset: Offset(0, -4 * lift),
          child: AnimatedScale(
            scale: active ? 1 : 0.72,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? color : Colors.transparent,
                border: active
                    ? null
                    : Border.all(color: AppColors.textMuted, width: 1.6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
