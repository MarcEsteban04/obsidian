import '../../../core/utils/url_utils.dart';

/// A saved link.
class LinkItem {
  const LinkItem({
    this.id,
    required this.url,
    required this.title,
    this.note = '',
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Null until the link has been stored.
  final int? id;
  final String url;
  final String title;
  final String note;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get host => UrlUtils.hostOf(url);

  LinkItem copyWith({
    int? id,
    String? url,
    String? title,
    String? note,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LinkItem(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      note: note ?? this.note,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
