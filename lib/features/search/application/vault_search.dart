import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../links/application/links_controller.dart';
import '../../links/domain/link_item.dart';
import '../../memories/application/memories_controller.dart';
import '../../memories/application/memory_folders_controller.dart';
import '../../memories/domain/memory_folder.dart';
import '../../memories/domain/memory_item.dart';
import '../../notes/application/notes_controller.dart';
import '../../notes/domain/note_item.dart';
import '../../passwords/application/passwords_controller.dart';
import '../../passwords/domain/password_entry.dart';

/// Everything in the vault that matches one query, grouped by kind.
class VaultSearchResults {
  const VaultSearchResults({
    this.links = const [],
    this.logins = const [],
    this.notes = const [],
    this.folders = const [],
    this.photos = const [],
  });

  final List<LinkItem> links;
  final List<PasswordEntry> logins;
  final List<NoteItem> notes;
  final List<MemoryFolder> folders;
  final List<MemoryItem> photos;

  int get total =>
      links.length +
      logins.length +
      notes.length +
      folders.length +
      photos.length;

  bool get isEmpty => total == 0;
}

/// Searches every section at once. Secrets are never matched against:
/// not passwords, and not the bodies of sensitive notes.
final vaultSearchProvider = Provider.family<VaultSearchResults, String>((
  ref,
  query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const VaultSearchResults();
  bool has(String field) => field.toLowerCase().contains(q);

  final links = ref.watch(linksControllerProvider).value ?? const [];
  final logins = ref.watch(passwordsControllerProvider).value ?? const [];
  final notes = ref.watch(notesControllerProvider).value ?? const [];
  final folders = ref.watch(memoryFoldersControllerProvider).value ?? const [];
  final photos = ref.watch(memoriesControllerProvider).value ?? const [];

  return VaultSearchResults(
    links: [
      for (final l in links)
        if (has(l.title) || has(l.url) || has(l.note)) l,
    ],
    logins: [
      for (final p in logins)
        if (has(p.title) || has(p.username) || has(p.website) || has(p.note)) p,
    ],
    notes: [
      for (final n in notes)
        if (has(n.title) || (!n.isSensitive && has(n.body))) n,
    ],
    folders: [
      for (final f in folders)
        if (has(f.name)) f,
    ],
    photos: [
      for (final m in photos)
        if (m.caption.isNotEmpty && has(m.caption)) m,
    ],
  );
});
