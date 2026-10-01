import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';

/// Compact Guardian for headers and cards: floats over a breathing disc and
/// shakes its head whenever [wiggleTrigger] changes.
class GuardianAvatar extends StatefulWidget {
  const GuardianAvatar({
    super.key,
    this.size = 140,
    this.wiggleTrigger = 0,
    this.backdrop = true,
    this.onDark = false,
  });

  /// Width of the mascot artwork.
  final double size;

  /// Bump this value to make the Guardian shake its head (e.g. wrong PIN).
  final int wiggleTrigger;

  /// Draw the grey stage disc behind the mascot.
  final bool backdrop;

  /// Use a translucent white disc, for ink cards.
  final bool onDark;

  @override
  State<GuardianAvatar> createState() => _GuardianAvatarState();
}

class _GuardianAvatarState extends State<GuardianAvatar>
    with TickerProviderStateMixin {
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _idle.stop();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  @override
  void didUpdateWidget(GuardianAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wiggleTrigger != widget.wiggleTrigger) {
      _wiggle.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _idle.dispose();
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final height = size / AppAssets.guardianAspect;

    return SizedBox(
      width: size,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _idle,
            builder: (context, _) {
              final pulse = (math.sin(_idle.value * 2 * math.pi) + 1) / 2;
              if (!widget.backdrop) return const SizedBox.shrink();
              // A quiet disc that breathes, so the mascot sits on a stage.
              return IgnorePointer(
                child: Transform.scale(
                  scale: 0.96 + 0.04 * pulse,
                  child: Container(
                    width: size * 0.96,
                    height: size * 0.96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.onDark
                          ? Colors.white.withValues(alpha: 0.07)
                          : AppColors.surface,
                      border: Border.all(
                        color: widget.onDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : AppColors.border,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: Listenable.merge([_idle, _wiggle]),
            builder: (context, child) {
              final bob = math.sin(_idle.value * 2 * math.pi) * size * 0.025;
              // Decaying side-to-side head shake.
              final t = _wiggle.value;
              final shake = math.sin(t * math.pi * 5) * (1 - t);
              return Transform.translate(
                offset: Offset(shake * size * 0.04, -bob),
                child: Transform.rotate(angle: shake * 0.12, child: child),
              );
            },
            child: Image.asset(
              AppAssets.guardianMascot,
              width: size,
              height: height,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ],
      ),
    );
  }
}
