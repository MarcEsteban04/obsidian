import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import 'floating_nav_bar.dart';

/// Squircle "+" beside the nav bar. Spins into an "×" while [open].
class QuickAddButton extends StatefulWidget {
  const QuickAddButton({
    super.key,
    required this.open,
    required this.onPressed,
  });

  final bool open;
  final VoidCallback onPressed;

  @override
  State<QuickAddButton> createState() => _QuickAddButtonState();
}

class _QuickAddButtonState extends State<QuickAddButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    const size = FloatingNavBar.height;

    return Semantics(
      button: true,
      label: widget.open ? 'Close quick add' : 'Quick add',
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: () {
          HapticFeedback.mediumImpact();
          widget.onPressed();
        },
        child: AnimatedScale(
          scale: _pressed ? 0.92 : 1,
          duration: const Duration(milliseconds: 110),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size / 2),
              gradient: AppColors.inkGradient,
            ),
            child: AnimatedRotation(
              turns: widget.open ? 0.125 : 0,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: const Icon(
                Icons.add_rounded,
                size: 34,
                color: AppColors.onInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
