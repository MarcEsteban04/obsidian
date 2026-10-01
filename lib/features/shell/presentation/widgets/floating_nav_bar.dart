import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../nav_destinations.dart';

/// Floating frosted-glass pill of tabs. A tinted indicator springs to the
/// active tab and takes on that section's colour.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const height = 76.0;
  static const _inset = 6.0;
  static const _radius = height / 2;

  @override
  Widget build(BuildContext context) {
    final active = navDestinations[currentIndex];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              color: const Color(0xFF15121E).withValues(alpha: 0.82),
              border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth =
                    (constraints.maxWidth - _inset * 2) /
                    navDestinations.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 480),
                      curve: Curves.easeOutBack,
                      left: _inset + itemWidth * currentIndex,
                      top: _inset,
                      bottom: _inset,
                      width: itemWidth,
                      child: TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: active.color),
                        duration: const Duration(milliseconds: 360),
                        builder: (context, color, _) => DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              _radius - _inset,
                            ),
                            color: color!.withValues(alpha: 0.15),
                            border: Border.all(
                              color: color.withValues(alpha: 0.3),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.withValues(alpha: 0.18),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _inset),
                      child: Row(
                        children: [
                          for (final (i, destination)
                              in navDestinations.indexed)
                            Expanded(
                              child: _NavItem(
                                destination: destination,
                                active: i == currentIndex,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onSelected(i);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.active,
    required this.onTap,
  });

  final NavDestination destination;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? destination.color : AppColors.textMuted;

    return Semantics(
      button: true,
      selected: active,
      label: destination.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: active ? 1.12 : 1,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: color),
                duration: const Duration(milliseconds: 260),
                builder: (context, c, _) => Icon(
                  active ? destination.activeIcon : destination.icon,
                  size: 24,
                  color: c,
                ),
              ),
            ),
            const SizedBox(height: 4),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 260),
              style: Theme.of(context).textTheme.labelMedium!.copyWith(
                fontSize: 11,
                letterSpacing: -0.1,
                color: active ? destination.color : AppColors.textMuted,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              ),
              child: Text(destination.label, maxLines: 1),
            ),
          ],
        ),
      ),
    );
  }
}
