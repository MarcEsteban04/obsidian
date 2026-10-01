import '../../../core/utils/plain_text.dart';

/// A link Obsidia found in an imported file.
class ImportedLink {
  const ImportedLink({required this.title, required this.url, this.note = ''});

  final String title;
  final String url;
  final String note;
}

/// An account login Obsidia found.
class ImportedLogin {
  const ImportedLogin({
    required this.title,
    this.username = '',
    required this.password,
    this.website = '',
    this.note = '',
  });

  final String title;
  final String username;
  final String password;
  final String website;
  final String note;
}

/// A secure note Obsidia found (codes, numbers, details).
class ImportedNote {
  const ImportedNote({
    required this.title,
    required this.body,
    this.sensitive = false,
  });

  final String title;
  final String body;
  final bool sensitive;
}

/// Everything Obsidia proposes to save from one file, for review.
class ImportDraft {
  const ImportDraft({
    this.summary = '',
    this.links = const [],
    this.logins = const [],
    this.notes = const [],
  });

  /// One or two sentences on what the file was.
  final String summary;
  final List<ImportedLink> links;
  final List<ImportedLogin> logins;
  final List<ImportedNote> notes;

  int get total => links.length + logins.length + notes.length;
  bool get isEmpty => total == 0;

  /// Reads the model's JSON leniently: unknown keys are ignored and
  /// entries missing what makes them useful are dropped.
  factory ImportDraft.fromJson(Map<String, Object?> json) {
    String str(Map m, String key) =>
        PlainText.of(m[key]?.toString().trim() ?? '');
    List<Map> list(String key) => switch (json[key]) {
      final List items => [
        for (final e in items)
          if (e is Map) e,
      ],
      _ => const [],
    };

    return ImportDraft(
      summary: PlainText.of(json['summary']?.toString().trim() ?? ''),
      links: [
        for (final m in list('links'))
          if (str(m, 'url').isNotEmpty)
            ImportedLink(
              title: str(m, 'title'),
              url: str(m, 'url'),
              note: str(m, 'note'),
            ),
      ],
      logins: [
        for (final m in list('logins'))
          if (str(m, 'password').isNotEmpty)
            ImportedLogin(
              title: str(m, 'title').isEmpty
                  ? str(m, 'website')
                  : str(m, 'title'),
              username: str(m, 'username'),
              password: str(m, 'password'),
              website: str(m, 'website'),
              note: str(m, 'note'),
            ),
      ],
      notes: [
        for (final m in list('notes'))
          if (str(m, 'body').isNotEmpty)
            ImportedNote(
              title: str(m, 'title'),
              body: str(m, 'body'),
              sensitive: m['sensitive'] == true,
            ),
      ],
    );
  }
}
