import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/storage/encrypted_media_store.dart';
import '../../../core/storage/picker_cache.dart';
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

  /// Files of deleted memories, kept briefly so the delete can be undone.
  final _pendingDeletes = <String, Timer>{};
  static const _undoWindow = Duration(seconds: 8);

  @override
  Future<List<MemoryItem>> build() async {
    final items = await _repo.fetchAll();
    // Tidy up files a crash may have left without a database row.
    unawaited(_store.deleteOrphans({for (final m in items) m.fileId}));
    unawaited(PickerCache.purge());
    return items;
  }

  /// Encrypts each picked photo into the vault, then deletes the picker's
  /// plaintext copy from the app cache. Returns how many failed.
  Future<int> importFiles(List<XFile> files) async {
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

  Future<void> toggleFavorite(MemoryItem item) async {
    final updated = item.copyWith(isFavorite: !item.isFavorite);
    await _repo.update(updated);
    _replace(updated);
  }

  /// Removes the memory now; its encrypted files go once the undo window
  /// passes (orphan cleanup catches them if the app closes first).
  Future<void> delete(MemoryItem item) async {
    _set(_items.where((m) => m.id != item.id).toList());
    await _repo.delete(item.id!);
    _pendingDeletes[item.fileId]?.cancel();
    _pendingDeletes[item.fileId] = Timer(_undoWindow, () {
      _pendingDeletes.remove(item.fileId);
      _store.delete(item.fileId);
    });
  }

  Future<void> restore(MemoryItem item) async {
    _pendingDeletes.remove(item.fileId)?.cancel();
    final restored = await _repo.insert(item);
    _set([..._items, restored]);
  }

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
