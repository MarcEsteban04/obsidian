/// A secure note: recovery codes, Wi-Fi details, ID numbers and the like.
class NoteItem {
  const NoteItem({
    this.id,
    required this.title,
    this.body = '',
    this.isSensitive = false,
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Null until the note has been stored.
  final int? id;
  final String title;
  final String body;

  /// Masked in lists and on open until revealed.
  final bool isSensitive;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Non-empty lines of [body], each copyable on its own.
  List<String> get lines => [
    for (final line in body.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  NoteItem copyWith({
    int? id,
    String? title,
    String? body,
    bool? isSensitive,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return NoteItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      isSensitive: isSensitive ?? this.isSensitive,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
