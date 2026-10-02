import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../files/application/files_controller.dart';
import '../../files/domain/vault_file.dart';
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
import '../../wallet/application/wallet_controller.dart';
import '../../wallet/domain/wallet_card.dart';

/// Everything in the vault that matches one query, grouped by kind.
class VaultSearchResults {
  const VaultSearchResults({
    this.links = const [],
    this.logins = const [],
    this.notes = const [],
    this.folders = const [],
    this.photos = const [],
    this.cards = const [],
    this.files = const [],
  });

  final List<LinkItem> links;
  final List<PasswordEntry> logins;
  final List<NoteItem> notes;
  final List<MemoryFolder> folders;
  final List<MemoryItem> photos;
  final List<WalletCard> cards;
  final List<VaultFile> files;

  int get total =>
      links.length +
      logins.length +
      notes.length +
      cards.length +
      files.length +
      folders.length +
      photos.length;

  bool get isEmpty => total == 0;
}

/// Searches every section at once. Secrets are never matched against:
/// not passwords, not the bodies of sensitive notes, and nothing on a
/// card but its name and kind.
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
  final cards = ref.watch(walletControllerProvider).value ?? const [];
  final files = ref.watch(filesControllerProvider).value ?? const [];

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
    cards: [
      for (final c in cards)
        if (has(c.title) || has(c.kind.label)) c,
    ],
    files: [
      for (final f in files)
        if (has(f.name) || has(f.note)) f,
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
