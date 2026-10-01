import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/vault_snack_bar.dart';
import '../../domain/chat_message.dart';
import 'obsidia_markdown.dart';

/// One turn: the user's words in an ink bubble on the right, Obsidia's
/// reply as plain text under its avatar on the left.
class ChatMessageView extends StatelessWidget {
  const ChatMessageView({super.key, required this.message, this.onRetry});

  final ChatMessage message;

  /// Shown on a failed reply.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return message.isUser ? _UserBubble(message.text) : _reply(context);
  }

  Widget _reply(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final thinking = !message.done && message.text.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 8,
          children: [
            const ObsidiaBadge(size: 26),
            Text(
              'Obsidia',
              style: text.labelLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 12),
          child: thinking
              ? const TypingDots()
              : message.text.isEmpty && message.error != null
              ? const SizedBox.shrink()
              : ObsidiaMarkdown(message.text),
        ),
        if (message.error != null) ...[
          const SizedBox(height: 8),
          _ErrorRow(error: message.error!, onRetry: onRetry),
        ] else if (message.done && message.text.isNotEmpty) ...[
          const SizedBox(height: 2),
          _CopyButton(text: message.text),
        ],
      ],
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            gradient: AppColors.inkGradient,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(22),
              bottomLeft: Radius.circular(22),
              bottomRight: Radius.circular(6),
            ),
          ),
          child: SelectableText(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.onInk,
              height: 1.45,
              fontSize: 15.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorRow extends StatelessWidget {
  const _ErrorRow({required this.error, this.onRetry});

  final String error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppColors.danger.withValues(alpha: 0.06),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 18,
            color: AppColors.danger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              error,
              style: text.bodySmall?.copyWith(color: AppColors.ink),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: AppColors.ink),
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({required this.text});

  final String text;

  static final _tags = RegExp(r'\[\[(link|login|note|folder|photo):\d+\]\]');

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        HapticFeedback.selectionClick();
        // Tags mean nothing outside the app.
        await Clipboard.setData(
          ClipboardData(text: text.replaceAll(_tags, '').trim()),
        );
        showVaultSnackBar(messenger, 'Reply copied');
      },
      icon: const Icon(Icons.copy_rounded, size: 15),
      label: const Text('Copy'),
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textMuted,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        minimumSize: const Size(0, 32),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

/// The Guardian in a small light disc: Obsidia's avatar.
class ObsidiaBadge extends StatelessWidget {
  const ObsidiaBadge({super.key, this.size = 28, this.onDark = false});

  final double size;

  /// On ink, a solid white disc, since the dark mascot vanishes otherwise.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: onDark ? AppColors.background : AppColors.surface,
        border: onDark ? null : Border.all(color: AppColors.border),
      ),
      padding: EdgeInsets.all(size * 0.08),
      child: Image.asset(
        AppAssets.guardianMascot,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

/// Three dots bouncing in turn while Obsidia thinks.
class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Obsidia is thinking',
      child: SizedBox(
        height: 24,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              for (var i = 0; i < 3; i++)
                Transform.translate(
                  offset: Offset(0, -4 * _bounce(_controller.value - i * 0.16)),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(
                        AppColors.textMuted,
                        AppColors.ink,
                        _bounce(_controller.value - i * 0.16),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 0 → 1 → 0 over the first half of each cycle, then rest.
  static double _bounce(double t) {
    final phase = t % 1;
    if (phase > 0.5) return 0;
    return math.sin(phase * 2 * math.pi);
  }
}
