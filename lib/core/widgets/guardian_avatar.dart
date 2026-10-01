import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../theme/app_colors.dart';

/// Compact Guardian for headers and cards: floats on a breathing aura and
/// shakes its head whenever [wiggleTrigger] changes.
class GuardianAvatar extends StatefulWidget {
  const GuardianAvatar({super.key, this.size = 140, this.wiggleTrigger = 0});

  /// Width of the mascot artwork.
  final double size;

  /// Bump this value to make the Guardian shake its head (e.g. wrong PIN).
  final int wiggleTrigger;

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
              return IgnorePointer(
                child: Container(
                  width: size * 1.2,
                  height: size * 1.2,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.accent.withValues(alpha: 0.3 + 0.14 * pulse),
                        AppColors.accentDeep.withValues(alpha: 0),
                      ],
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
