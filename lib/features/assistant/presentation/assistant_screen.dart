import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/guardian_avatar.dart';
import '../../../core/widgets/pressable.dart';
import '../application/assistant_controller.dart';
import '../data/ai_providers.dart';
import '../../import/presentation/import_actions.dart';
import '../domain/chat_message.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_message_view.dart';

/// Chat with Obsidia, the vault's AI guardian. [initialAsk] is sent as
/// soon as the screen opens (from search or a suggestion elsewhere).
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key, this.initialAsk});

  final String? initialAsk;

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  AssistantController get _chat =>
      ref.read(assistantControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final ask = widget.initialAsk?.trim() ?? '';
    if (ask.isNotEmpty && AiProviders.available) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _chat.send(ask));
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await ConfirmSheet.show(
      context,
      title: 'Start a new chat?',
      message: 'This conversation with Obsidia will be cleared.',
      icon: Icons.delete_sweep_outlined,
      confirmLabel: 'Clear chat',
    );
    if (confirmed) _chat.reset();
  }

  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(assistantControllerProvider);
    final busy = messages.isNotEmpty && !messages.last.done;
    final available = AiProviders.available;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              _Header(
                busy: busy,
                available: available,
                canReset: messages.isNotEmpty,
                onReset: _confirmReset,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => FocusScope.of(context).unfocus(),
                  behavior: HitTestBehavior.translucent,
                  child: messages.isEmpty
                      ? _Intro(available: available, onAsk: _chat.send)
                      : _Conversation(messages: messages, onRetry: _chat.retry),
                ),
              ),
              ChatComposer(
                busy: busy,
                enabled: available,
                onSend: _chat.send,
                onStop: _chat.stop,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.busy,
    required this.available,
    required this.canReset,
    required this.onReset,
  });

  final bool busy;
  final bool available;
  final bool canReset;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = !available
        ? 'Offline · no API key'
        : busy
        ? 'Thinking…'
        : 'Your vault’s guardian';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          CircleIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Close',
            onPressed: () => context.pop(),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 10,
              children: [
                const ObsidiaBadge(size: 36),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Obsidia',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Row(
                      spacing: 5,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: available
                                ? AppColors.success
                                : AppColors.textMuted,
                          ),
                        ),
                        Text(
                          status,
                          style: text.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Opacity(
            opacity: canReset ? 1 : 0.35,
            child: CircleIconButton(
              icon: Icons.add_comment_outlined,
              tooltip: 'New chat',
              onPressed: canReset ? onReset : () {},
            ),
          ),
        ],
      ),
    );
  }
}

/// First screen: the Guardian, what Obsidia can do, and starter questions.
class _Intro extends StatelessWidget {
  const _Intro({required this.available, required this.onAsk});

  final bool available;
  final ValueChanged<String> onAsk;

  static const _suggestions = [
    (
      icon: Icons.health_and_safety_outlined,
      text: 'Which passwords should I change?',
    ),
    (icon: Icons.inventory_2_outlined, text: "What's in my vault?"),
    (icon: Icons.wifi_rounded, text: 'Where did I save my Wi-Fi details?'),
    (icon: Icons.school_outlined, text: 'How do I make a strong passphrase?'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      children: [
        const Center(child: GuardianAvatar(size: 150)),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Hi, I’m Obsidia',
          textAlign: TextAlign.center,
          style: text.headlineMedium?.copyWith(fontSize: 30),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'I can find things in your vault, check your password health, and '
          'answer security questions.',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (available) ...[
          for (final s in _suggestions) ...[
            _Suggestion(icon: s.icon, text: s.text, onTap: () => onAsk(s.text)),
            const SizedBox(height: AppSpacing.sm),
          ],
          _Suggestion(
            icon: Icons.upload_file_rounded,
            text: 'Import a file for me to read',
            trailing: Icons.arrow_forward_rounded,
            onTap: () => ImportActions.pick(context),
          ),
          const SizedBox(height: AppSpacing.sm),
        ] else
          const _NoKeyNotice(),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.shield_outlined,
                size: 15,
                color: AppColors.textMuted,
              ),
            ),
            Flexible(
              child: Text(
                'In chat, Obsidia sees names and dates only, never your '
                'passwords, usernames or note contents. Files you import are '
                'sent so it can read them. Chats vanish when the vault locks.',
                style: text.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.icon,
    required this.text,
    required this.onTap,
    this.trailing = Icons.arrow_upward_rounded,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final IconData trailing;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: AppColors.background,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          spacing: 12,
          children: [
            Icon(icon, size: 20, color: AppColors.ink),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            Icon(trailing, size: 18, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _NoKeyNotice extends StatelessWidget {
  const _NoKeyNotice();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: AppColors.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            'Obsidia needs an API key',
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            'Add a Groq, Gemini or OpenAI key to .env.local, then run the app '
            'with --dart-define-from-file=.env.local.',
            style: text.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// The messages, newest at the bottom; the list is reversed so it stays
/// pinned there while a reply streams in.
class _Conversation extends StatelessWidget {
  const _Conversation({required this.messages, required this.onRetry});

  final List<ChatMessage> messages;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      reverse: true,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      itemCount: messages.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
      itemBuilder: (context, i) {
        final index = messages.length - 1 - i;
        final message = messages[index];
        return ChatMessageView(
          message: message,
          // Only the latest reply can be retried.
          onRetry: index == messages.length - 1 ? onRetry : null,
        );
      },
    );
  }
}
