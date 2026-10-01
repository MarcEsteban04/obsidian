import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/url_utils.dart';
import '../../links/application/links_controller.dart';
import '../../memories/application/memories_controller.dart';
import '../../notes/application/notes_controller.dart';
import '../../passwords/application/passwords_controller.dart';
import '../domain/import_draft.dart';

/// Which reviewed items to keep, by position in the [ImportDraft] lists.
class ImportChoice {
  const ImportChoice({
    required this.links,
    required this.logins,
    required this.notes,
  });

  final Set<int> links;
  final Set<int> logins;
  final Set<int> notes;

  int get count => links.length + logins.length + notes.length;
}

final importSaverProvider = Provider<ImportSaver>(ImportSaver.new);

/// Writes reviewed import items into the vault, and spots ones already in
/// it so the review can leave them unticked.
class ImportSaver {
  ImportSaver(this._ref);

  final Ref _ref;

  /// Sections load when first opened; duplicate checks and saves need
  /// them all in.
  Future<void> ready() => Future.wait<Object?>([
    _ref.read(linksControllerProvider.future),
    _ref.read(passwordsControllerProvider.future),
    _ref.read(notesControllerProvider.future),
    _ref.read(memoriesControllerProvider.future),
  ]).catchError((_) => const <Object?>[]);

  bool hasLink(ImportedLink link) {
    final url = UrlUtils.normalize(link.url);
    return (_ref.read(linksControllerProvider).value ?? const []).any(
      (l) => l.url == url,
    );
  }

  bool hasLogin(ImportedLogin login) =>
      (_ref.read(passwordsControllerProvider).value ?? const []).any(
        (p) =>
            p.title.toLowerCase() == login.title.toLowerCase() &&
            p.username == login.username &&
            p.password == login.password,
      );

  bool hasNote(ImportedNote note) =>
      (_ref.read(notesControllerProvider).value ?? const []).any(
        (n) => n.body.trim() == note.body.trim(),
      );

  /// Saves the chosen items (and the image itself into Photos, when
  /// [image] is given). Returns how many things were saved.
  Future<int> save(
    ImportDraft draft,
    ImportChoice choice, {
    Uint8List? image,
    String imageName = 'import.jpg',
  }) async {
    await ready();
    var saved = 0;

    final links = _ref.read(linksControllerProvider.notifier);
    for (final i in choice.links) {
      final link = draft.links[i];
      if (!UrlUtils.isValid(link.url)) continue;
      await links.save(
        url: link.url,
        title: link.title,
        note: link.note,
        isFavorite: false,
      );
      saved++;
    }

    final logins = _ref.read(passwordsControllerProvider.notifier);
    for (final i in choice.logins) {
      final login = draft.logins[i];
      await logins.save(
        title: login.title.isEmpty ? 'Imported login' : login.title,
        username: login.username,
        password: login.password,
        website: login.website,
        note: login.note,
        isFavorite: false,
      );
      saved++;
    }

    final notes = _ref.read(notesControllerProvider.notifier);
    for (final i in choice.notes) {
      final note = draft.notes[i];
      await notes.save(
        title: note.title,
        body: note.body,
        isSensitive: note.sensitive,
        isFavorite: false,
      );
      saved++;
    }

    if (image != null) {
      final failed = await _ref
          .read(memoriesControllerProvider.notifier)
          .importFiles([XFile.fromData(image, name: imageName)]);
      if (failed == 0) saved++;
    }
    return saved;
  }
}
