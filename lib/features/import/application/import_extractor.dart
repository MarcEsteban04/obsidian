import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../assistant/data/ai_client.dart';
import '../data/document_reader.dart';
import '../domain/import_draft.dart';

final importExtractorProvider = Provider<ImportExtractor>(
  (ref) => ImportExtractor(ref.read(aiClientProvider)),
);

/// Asks Obsidia to pull links, logins and notes out of a document.
class ImportExtractor {
  ImportExtractor(this._ai);

  final AiClient _ai;

  static const _system = '''
You read a file the user imported into "Obsidian", their private vault app, and pull out what is worth saving. Reply with ONLY this JSON object:
{
  "summary": "one short sentence on what the file is",
  "links": [{"title": "", "url": "", "note": ""}],
  "logins": [{"title": "", "username": "", "password": "", "website": "", "note": ""}],
  "notes": [{"title": "", "body": "", "sensitive": false}]
}
Rules:
- logins: only accounts that come with a password or PIN. Copy passwords, usernames and emails exactly, character for character. Title is the service name ("Netflix"); website is its address if known.
- links: web addresses worth keeping, with a short human title and, if useful, why it matters as the note. Full URLs. No duplicates, and leave out a login's own site.
- notes: everything else worth keeping: recovery or backup codes, Wi-Fi details, licence keys, ID, card or account numbers, addresses, instructions. Put one fact per line in body, copied exactly. Set sensitive to true for codes, keys, numbers and anything private.
- Never invent or guess anything that is not in the file. Leave unknown fields as "".
- If nothing is worth saving, return empty lists.''';

  Future<ImportDraft> extract(ImportedDocument document) async {
    final user = StringBuffer('File: "${document.name}"\n');
    if (document.truncated) {
      user.writeln('(Only the first part of the file is included.)');
    }
    if (document.text.isNotEmpty) {
      user
        ..writeln('Contents:')
        ..writeln(document.text);
    } else {
      user.writeln(
        document.kind == DocumentKind.pdf
            ? 'The attached images are the pages of a scanned PDF.'
            : 'The attached image is the file.',
      );
    }

    final raw = await _ai.completeJson(
      system: _system,
      user: user.toString(),
      images: document.images,
    );
    return ImportDraft.fromJson(_decode(raw));
  }

  /// Tolerates a reply wrapped in a code fence or chatter around the JSON.
  static Map<String, Object?> _decode(String raw) {
    final start = raw.indexOf('{');
    final end = raw.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw const AiUnavailable(
        "Obsidia's answer couldn't be read. Try again.",
      );
    }
    try {
      return jsonDecode(raw.substring(start, end + 1)) as Map<String, Object?>;
    } on FormatException {
      throw const AiUnavailable(
        "Obsidia's answer couldn't be read. Try again.",
      );
    }
  }
}
