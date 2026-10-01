import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../vault_pillars.dart';

/// `Guard your {links|memories|passwords}.` — the last word rolls between
/// pillars in white, over a quieter grey lead-in. Sits on an ink panel.
class PillarHeadline extends StatelessWidget {
  const PillarHeadline({super.key, required this.pillar});

  final VaultPillar pillar;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displaySmall?.copyWith(
      fontSize: 40,
      height: 1.08,
      letterSpacing: -1.4,
      fontWeight: FontWeight.w800,
    );
    final currentKey = ValueKey(pillar.word);

    return Semantics(
      header: true,
      label: 'Guard your ${pillar.word}.',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Guard your',
            style: style?.copyWith(color: AppColors.onInkMuted),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 480),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, ?current],
            ),
            transitionBuilder: (child, animation) {
              // New word rises in from below; the old one exits upward.
              final incoming = child.key == currentKey;
              return AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  final hidden = 1 - animation.value;
                  return ImageFiltered(
                    imageFilter: ImageFilter.blur(
                      sigmaX: hidden * 6,
                      sigmaY: hidden * 6,
                    ),
                    child: FractionalTranslation(
                      translation: Offset(
                        0,
                        (incoming ? 0.45 : -0.45) * hidden,
                      ),
                      child: Opacity(opacity: animation.value, child: child),
                    ),
                  );
                },
                child: child,
              );
            },
            child: Text(
              '${pillar.word}.',
              key: currentKey,
              style: style?.copyWith(color: AppColors.onInk),
            ),
          ),
        ],
      ),
    );
  }
}
