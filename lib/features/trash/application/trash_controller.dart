import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/trash.dart';
import '../../../core/storage/encrypted_media_store.dart';
import '../../../core/utils/relative_date.dart';
import '../../capsules/application/capsules_controller.dart';
import '../../capsules/data/capsules_repository.dart';
import '../../capsules/domain/capsule.dart';
import '../../links/application/links_controller.dart';
import '../../links/data/links_repository.dart';
import '../../links/domain/link_item.dart';
import '../../memories/application/memories_controller.dart';
import '../../memories/data/memories_repository.dart';
import '../../memories/domain/memory_item.dart';
import '../../notes/application/notes_controller.dart';
import '../../notes/data/notes_repository.dart';
import '../../notes/domain/note_item.dart';
import '../../passwords/application/passwords_controller.dart';
import '../../passwords/data/passwords_repository.dart';
import '../../passwords/domain/password_entry.dart';
import '../domain/trash_entry.dart';

final trashControllerProvider =
    AsyncNotifierProvider<TrashController, List<TrashEntry>>(
      TrashController.new,
    );

/// Recently deleted across the whole vault, most recent first. Things are
/// erased for good [Trash.keepFor] after being deleted.
class TrashController extends AsyncNotifier<List<TrashEntry>> {
  @override
  Future<List<TrashEntry>> build() async {
    final (links, logins, notes, photos, capsules) = await (
      ref.read(linksRepositoryProvider).fetchDeleted(),
      ref.read(passwordsRepositoryProvider).fetchDeleted(),
      ref.read(notesRepositoryProvider).fetchDeleted(),
      ref.read(memoriesRepositoryProvider).fetchDeleted(),
      ref.read(capsulesRepositoryProvider).fetchDeleted(),
    ).wait;

    return [
      for (final (l, at) in links)
        TrashEntry(
          kind: TrashKind.link,
          id: l.id!,
          title: l.title,
          subtitle: l.host,
          deletedAt: at,
          item: l,
        ),
      for (final (p, at) in logins)
        TrashEntry(
          kind: TrashKind.login,
          id: p.id!,
          title: p.title,
          subtitle: p.username.isEmpty ? p.host : p.username,
          deletedAt: at,
          item: p,
        ),
      for (final (n, at) in notes)
        TrashEntry(
          kind: TrashKind.note,
          id: n.id!,
          title: n.title,
          subtitle: n.isSensitive ? 'Sensitive note' : 'Note',
          deletedAt: at,
          item: n,
        ),
      for (final (m, at) in photos)
        TrashEntry(
          kind: TrashKind.photo,
          id: m.id!,
          title: m.caption.isEmpty ? 'Photo' : m.caption,
          subtitle: RelativeDate.full(m.createdAt),
          deletedAt: at,
          item: m,
        ),
      for (final (c, at) in capsules)
        TrashEntry(
          kind: TrashKind.capsule,
          id: c.id!,
          title: c.title,
          subtitle: 'Time capsule',
          deletedAt: at,
          item: c,
        ),
    ]..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
  }

  /// Puts [entry] back where it came from.
  Future<void> restore(TrashEntry entry) async {
    switch (entry.kind) {
      case TrashKind.link:
        await ref
            .read(linksControllerProvider.notifier)
            .restore(entry.item as LinkItem);
      case TrashKind.login:
        await ref
            .read(passwordsControllerProvider.notifier)
            .restore(entry.item as PasswordEntry);
      case TrashKind.note:
        await ref
            .read(notesControllerProvider.notifier)
            .restore(entry.item as NoteItem);
      case TrashKind.photo:
        await ref
            .read(memoriesControllerProvider.notifier)
            .restore(entry.item as MemoryItem);
      case TrashKind.capsule:
        await ref
            .read(capsulesControllerProvider.notifier)
            .restore(entry.item as Capsule);
    }
  }

  /// Erases [entries] for good, files included.
  Future<void> erase(List<TrashEntry> entries) async {
    final memories = ref.read(memoriesRepositoryProvider);
    final store = ref.read(mediaStoreProvider);

    Future<void> erasePhotos(List<MemoryItem> photos) async {
      await memories.deleteAll([for (final m in photos) m.id!]);
      for (final m in photos) {
        await store.delete(m.fileId);
      }
    }

    for (final entry in entries) {
      switch (entry.kind) {
        case TrashKind.link:
          await ref.read(linksRepositoryProvider).delete(entry.id);
        case TrashKind.login:
          await ref.read(passwordsRepositoryProvider).delete(entry.id);
        case TrashKind.note:
          await ref.read(notesRepositoryProvider).delete(entry.id);
        case TrashKind.photo:
          await erasePhotos([entry.item as MemoryItem]);
        case TrashKind.capsule:
          await erasePhotos(
            await memories.fetchCapsulePhotos(entry.id, includeDeleted: true),
          );
          await ref.read(capsulesRepositoryProvider).delete(entry.id);
      }
    }
    ref.invalidateSelf();
  }

  Future<void> emptyAll() async => erase(await future);

  /// Erases whatever has sat in Recently deleted longer than
  /// [Trash.keepFor]. Run once each time the vault opens.
  Future<void> purgeExpired() async {
    final now = DateTime.now();
    final expired = [
      for (final e in await future)
        if (!e.erasesAt.isAfter(now)) e,
    ];
    if (expired.isNotEmpty) await erase(expired);
  }
}
