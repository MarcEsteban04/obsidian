enum ChatRole { user, assistant }

/// One turn in the conversation with Obsidia.
class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    this.error,
    this.done = true,
  });

  final ChatRole role;
  final String text;

  /// Why the reply failed, if it did.
  final String? error;

  /// False while the reply is still streaming in.
  final bool done;

  bool get isUser => role == ChatRole.user;

  ChatMessage copyWith({String? text, String? Function()? error, bool? done}) {
    return ChatMessage(
      role: role,
      text: text ?? this.text,
      error: error != null ? error() : this.error,
      done: done ?? this.done,
    );
  }
}
