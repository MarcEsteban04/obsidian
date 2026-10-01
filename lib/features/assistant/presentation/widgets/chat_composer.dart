import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Message field with a send button that turns into stop while Obsidia
/// is replying.
class ChatComposer extends StatefulWidget {
  const ChatComposer({
    super.key,
    required this.busy,
    required this.enabled,
    required this.onSend,
    required this.onStop,
  });

  final bool busy;
  final bool enabled;
  final ValueChanged<String> onSend;
  final VoidCallback onStop;

  @override
  State<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends State<ChatComposer> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSend =>
      widget.enabled && !widget.busy && _controller.text.trim().isNotEmpty;

  void _send() {
    if (!_canSend) return;
    widget.onSend(_controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final showStop = widget.busy;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page - 4,
        AppSpacing.sm,
        AppSpacing.page - 4,
        AppSpacing.md,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 4, 5, 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: AppColors.background,
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: TextField(
                  controller: _controller,
                  enabled: widget.enabled,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  style: text.bodyLarge?.copyWith(fontSize: 15.5),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    hintText: widget.enabled
                        ? 'Ask Obsidia anything…'
                        : 'Obsidia is offline',
                    hintStyle: text.bodyLarge?.copyWith(
                      fontSize: 15.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 1),
              child: _RoundButton(
                icon: showStop
                    ? Icons.stop_rounded
                    : Icons.arrow_upward_rounded,
                tooltip: showStop ? 'Stop' : 'Send',
                active: showStop || _canSend,
                onPressed: showStop ? widget.onStop : (_canSend ? _send : null),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? AppColors.ink : AppColors.surfaceHighlight,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Icon(
              icon,
              size: 22,
              color: active ? AppColors.onInk : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
