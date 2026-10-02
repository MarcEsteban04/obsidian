import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/database/app_database.dart';
import '../../../core/storage/encrypted_media_store.dart';
import '../../../core/storage/media_references.dart';
import '../../../core/storage/picker_cache.dart';
import '../../trash/application/trash_controller.dart';
import '../data/memories_repository.dart';
import '../domain/memory_item.dart';

final memoriesControllerProvider =
    AsyncNotifierProvider<MemoriesController, List<MemoryItem>>(
      MemoriesController.new,
    );

/// Progress of an ongoing import, or null when idle.
final memoryImportProgressProvider =
    NotifierProvider<MemoryImportProgress, ({int done, int total})?>(
      MemoryImportProgress.new,
    );

class MemoryImportProgress extends Notifier<({int done, int total})?> {
  @override
  ({int done, int total})? build() => null;

  void set(({int done, int total})? value) => state = value;
}

/// All saved photos, newest first.
class MemoriesController extends AsyncNotifier<List<MemoryItem>> {
  MemoriesRepository get _repo => ref.read(memoriesRepositoryProvider);
  EncryptedMediaStore get _store => ref.read(mediaStoreProvider);

  List<MemoryItem> get _items => state.value ?? const [];

  @override
  Future<List<MemoryItem>> build() async {
    final rows = await _repo.fetchAll();

    // Self-repair: drop entries whose encrypted files have gone missing,
    // so a broken row can't break the grid or a backup.
    final items = <MemoryItem>[];
    for (final item in rows) {
      if (await _store.exists(item.fileId)) {
        items.add(item);
      } else {
        await _repo.delete(item.id!);
      }
    }

    // Tidy up files a crash may have left without a database row. Deleted
    // photos and wallet cards still have rows, so their files are kept.
    unawaited(
      MediaReferences.inUse(ref.read(appDatabaseProvider))
          .then(_store.deleteOrphans),
    );
    unawaited(PickerCache.purge());
    return items;
  }

  /// Encrypts each picked photo into the vault (filed in [folderId], if
  /// given), then deletes the picker's plaintext copy from the app cache.
  /// Returns how many failed.
  Future<int> importFiles(List<XFile> files, {int? folderId}) async {
    final progress = ref.read(memoryImportProgressProvider.notifier);
    var failed = 0;
    progress.set((done: 0, total: files.length));

    for (final (i, file) in files.indexed) {
      try {
        final stored = await _store.importImage(await file.readAsBytes());
        final now = DateTime.now();
        final item = await _repo.insert(
          MemoryItem(
            fileId: stored.fileId,
            folderId: folderId,
            width: stored.width,
            height: stored.height,
            sizeBytes: stored.sizeBytes,
            createdAt: now,
            updatedAt: now,
          ),
        );
        _set([item, ..._items]);
      } on Object {
        failed++;
      } finally {
        await _deleteQuietly(file.path);
        progress.set((done: i + 1, total: files.length));
      }
    }

    await PickerCache.purge();
    progress.set(null);
    return failed;
  }

  Future<void> setCaption(MemoryItem item, String caption) async {
    final updated = item.copyWith(
      caption: caption.trim(),
      updatedAt: DateTime.now(),
    );
    await _repo.update(updated);
    _replace(updated);
  }

  /// Files every one of [items] in [folderId] (or unsorted when null).
  Future<void> moveManyToFolder(List<MemoryItem> items, int? folderId) async {
    await _updateMany([
      for (final m in items) m.copyWith(folderId: () => folderId),
    ]);
  }

  Future<void> setFavoriteMany(List<MemoryItem> items, bool favorite) async {
    await _updateMany([
      for (final m in items) m.copyWith(isFavorite: favorite),
    ]);
  }

  Future<void> _updateMany(List<MemoryItem> updated) async {
    await _repo.updateAll(updated);
    final byId = {for (final m in updated) m.id: m};
    _set([for (final m in _items) byId[m.id] ?? m]);
  }

  /// Called after a folder is deleted: its photos become unsorted.
  void forgetFolder(int folderId) {
    _set([
      for (final m in _items)
        m.folderId == folderId ? m.copyWith(folderId: () => null) : m,
    ]);
  }

  Future<void> toggleFavorite(MemoryItem item) async {
    final updated = item.copyWith(isFavorite: !item.isFavorite);
    await _repo.update(updated);
    _replace(updated);
  }

  /// Moves photos to Recently deleted; their files stay until they're
  /// erased for good there.
  Future<void> delete(MemoryItem item) => deleteMany([item]);

  Future<void> deleteMany(List<MemoryItem> items) async {
    final ids = {for (final m in items) m.id};
    _set(_items.where((m) => !ids.contains(m.id)).toList());
    await _repo.trashAll([for (final m in items) m.id!]);
    ref.invalidate(trashControllerProvider);
  }

  /// Brings photos back from Recently deleted (also the Undo). Returns how
  /// many could be restored (a photo whose file is gone can't be).
  Future<int> restoreMany(List<MemoryItem> items) async {
    final back = [
      for (final item in items)
        if (await _store.exists(item.fileId)) item,
    ];
    await _repo.untrashAll([for (final m in back) m.id!]);
    final ids = {for (final m in back) m.id};
    _set([..._items.where((m) => !ids.contains(m.id)), ...back]);
    ref.invalidate(trashControllerProvider);
    return back.length;
  }

  Future<bool> restore(MemoryItem item) async => await restoreMany([item]) == 1;

  void _replace(MemoryItem item) {
    _set([for (final m in _items) m.id == item.id ? item : m]);
  }

  void _set(List<MemoryItem> items) {
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = AsyncData(items);
  }

  static Future<void> _deleteQuietly(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone, or not ours to delete.
    }
  }
}
