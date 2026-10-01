import '../../../core/security/password_strength.dart';
import '../../../core/utils/url_utils.dart';

/// A saved account login.
class PasswordEntry {
  const PasswordEntry({
    this.id,
    required this.title,
    this.username = '',
    required this.password,
    this.website = '',
    this.note = '',
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
    required this.passwordChangedAt,
  });

  /// Null until the entry has been stored.
  final int? id;
  final String title;
  final String username;
  final String password;

  /// Normalised URL, or empty.
  final String website;
  final String note;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// When [password] last changed, for "rotate old passwords" hints.
  final DateTime passwordChangedAt;

  String get host => website.isEmpty ? '' : UrlUtils.hostOf(website);

  PasswordStrength get strength => PasswordStrength.of(password);

  PasswordEntry copyWith({
    int? id,
    String? title,
    String? username,
    String? password,
    String? website,
    String? note,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? passwordChangedAt,
  }) {
    return PasswordEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      username: username ?? this.username,
      password: password ?? this.password,
      website: website ?? this.website,
      note: note ?? this.note,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      passwordChangedAt: passwordChangedAt ?? this.passwordChangedAt,
    );
  }
}
