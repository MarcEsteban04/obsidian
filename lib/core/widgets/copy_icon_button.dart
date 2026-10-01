import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Copy icon that confirms in place with a brief checkmark, for spots
/// where a snackbar would be hidden (e.g. inside bottom sheets).
class CopyIconButton extends StatefulWidget {
  const CopyIconButton({
    super.key,
    required this.tooltip,
    required this.onCopy,
  });

  final String tooltip;
  final Future<void> Function() onCopy;

  @override
  State<CopyIconButton> createState() => _CopyIconButtonState();
}

class _CopyIconButtonState extends State<CopyIconButton> {
  bool _copied = false;
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    HapticFeedback.selectionClick();
    await widget.onCopy();
    if (!mounted) return;
    _reset?.cancel();
    setState(() => _copied = true);
    _reset = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _copied ? 'Copied' : widget.tooltip,
      onPressed: _copy,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          _copied ? Icons.check_rounded : Icons.copy_rounded,
          key: ValueKey(_copied),
          size: 20,
          color: _copied ? AppColors.success : AppColors.accentBright,
        ),
      ),
    );
  }
}
