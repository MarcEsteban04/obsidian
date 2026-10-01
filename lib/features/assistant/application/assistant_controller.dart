import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../data/ai_client.dart';
import '../domain/chat_message.dart';
import 'vault_context.dart';

final assistantControllerProvider =
    NotifierProvider<AssistantController, List<ChatMessage>>(
      AssistantController.new,
    );

/// The conversation with Obsidia. Kept in memory only, and wiped the
/// moment the vault locks.
class AssistantController extends Notifier<List<ChatMessage>> {
  StreamSubscription<String>? _reply;

  /// How many earlier turns go along with each question.
  static const _historyTurns = 12;

  @override
  List<ChatMessage> build() {
    ref
      ..listen(authControllerProvider.select((s) => s.status), (_, status) {
        if (status != AuthStatus.unlocked) reset();
      })
      ..onDispose(() => _reply?.cancel());
    return const [];
  }

  bool get busy => _reply != null;

  void send(String question) {
    final text = question.trim();
    if (text.isEmpty || busy) return;

    final history = [
      for (final m in state)
        if (m.error == null && m.text.isNotEmpty)
          (role: m.isUser ? 'user' : 'assistant', content: m.text),
    ];
    final recent = history.length > _historyTurns
        ? history.sublist(history.length - _historyTurns)
        : history;

    state = [
      ...state,
      ChatMessage(role: ChatRole.user, text: text),
      const ChatMessage(role: ChatRole.assistant, text: '', done: false),
    ];

    final client = ref.read(aiClientProvider);
    final buffer = StringBuffer();
    // The vault snapshot waits for every section to load first, so a
    // tab that hasn't been opened yet doesn't read as empty.
    _reply = Stream.fromFuture(VaultContext.systemPrompt(ref))
        .asyncExpand(
          (system) => client.stream([
            (role: 'system', content: system),
            ...recent,
            (role: 'user', content: text),
          ]),
        )
        .listen(
          (piece) {
            buffer.write(piece);
            _updateLast((m) => m.copyWith(text: buffer.toString()));
          },
          onError: (Object error) {
            _reply = null;
            _updateLast(
              (m) => m.copyWith(
                done: true,
                error: () => error is AiUnavailable
                    ? error.message
                    : 'Something went wrong. Try again.',
              ),
            );
          },
          onDone: () {
            _reply = null;
            _updateLast((m) => m.copyWith(done: true));
          },
          cancelOnError: true,
        );
  }

  /// Stops the reply where it is.
  void stop() {
    _reply?.cancel();
    _reply = null;
    _updateLast((m) => m.copyWith(done: true));
  }

  /// Asks the last question again after a failed reply.
  void retry() {
    if (busy || state.length < 2) return;
    final question = state[state.length - 2];
    if (!question.isUser) return;
    state = state.sublist(0, state.length - 2);
    send(question.text);
  }

  /// Starts a fresh conversation.
  void reset() {
    _reply?.cancel();
    _reply = null;
    state = const [];
  }

  void _updateLast(ChatMessage Function(ChatMessage) change) {
    if (state.isEmpty || state.last.isUser) return;
    state = [...state.sublist(0, state.length - 1), change(state.last)];
  }
}
