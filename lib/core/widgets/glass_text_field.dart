import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Flat frosted text field. The border lights up violet while focused and
/// red when [errorText] is set.
class GlassTextField extends StatefulWidget {
  const GlassTextField({
    super.key,
    required this.controller,
    this.hint,
    this.prefixIcon,
    this.suffix,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.minLines = 1,
    this.maxLines = 1,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.secret = false,
    this.obscured = true,
  });

  final TextEditingController controller;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffix;
  final String? errorText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final bool autofocus;
  final int minLines;
  final int maxLines;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// Password-style input: monospace, no autocorrect or suggestions.
  final bool secret;

  /// Whether a [secret] field is currently masked.
  final bool obscured;

  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  void _onFocusChange() => setState(() => _focused = _focus.hasFocus);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasError = widget.errorText != null;
    final edge = hasError
        ? AppColors.danger.withValues(alpha: 0.7)
        : _focused
        ? AppColors.accent.withValues(alpha: 0.7)
        : Colors.white.withValues(alpha: 0.08);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: Colors.white.withValues(alpha: _focused ? 0.06 : 0.04),
            border: Border.all(color: edge, width: _focused ? 1.4 : 1),
          ),
          child: Row(
            crossAxisAlignment: widget.maxLines > 1
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (widget.prefixIcon != null)
                Padding(
                  // Multi-line fields align the icon with the first line of text.
                  padding: EdgeInsets.only(
                    left: 16,
                    top: widget.maxLines > 1 ? 16 : 2,
                  ),
                  child: Icon(
                    widget.prefixIcon,
                    size: 20,
                    color: _focused
                        ? AppColors.accentBright
                        : AppColors.textMuted,
                  ),
                ),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  textCapitalization: widget.textCapitalization,
                  minLines: widget.minLines,
                  maxLines: widget.maxLines,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  obscureText: widget.secret && widget.obscured,
                  // Secrets never feed autocorrect or the keyboard's memory.
                  autocorrect: !widget.secret,
                  enableSuggestions: !widget.secret,
                  enableIMEPersonalizedLearning: !widget.secret,
                  style: widget.secret
                      ? text.bodyLarge?.copyWith(
                          fontFamily: AppTheme.monoFamily,
                          letterSpacing: 0.5,
                        )
                      : text.bodyLarge,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: widget.hint,
                    hintStyle: text.bodyLarge?.copyWith(
                      color: AppColors.textMuted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                  ),
                ),
              ),
              if (widget.suffix != null)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: widget.suffix,
                ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          child: hasError
              ? Padding(
                  padding: const EdgeInsets.only(left: 6, top: 8),
                  child: Text(
                    widget.errorText!,
                    style: text.bodySmall?.copyWith(color: AppColors.danger),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
