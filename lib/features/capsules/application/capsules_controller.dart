import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/storage/encrypted_media_store.dart';
import '../../../core/storage/picker_cache.dart';
import '../../memories/application/memories_controller.dart';
import '../../memories/application/memory_folders_controller.dart';
import '../../memories/data/memories_repository.dart';
import '../../memories/domain/memory_folder.dart';
import '../../memories/domain/memory_item.dart';
import '../../trash/application/trash_controller.dart';
import '../data/capsules_repository.dart';
import '../domain/capsule.dart';

final capsulesControllerProvider =
    AsyncNotifierProvider<CapsulesController, List<Capsule>>(
      CapsulesController.new,
    );

/// A capsule's photos. Only meant to be read once it has been opened.
final capsulePhotosProvider = FutureProvider.autoDispose
    .family<List<MemoryItem>, int>(
      (ref, capsuleId) =>
          ref.read(memoriesRepositoryProvider).fetchCapsulePhotos(capsuleId),
    );

/// Time capsules, soonest to open first.
class CapsulesController extends AsyncNotifier<List<Capsule>> {
  CapsulesRepository get _repo => ref.read(capsulesRepositoryProvider);

  List<Capsule> get _capsules => state.value ?? const [];

  @override
  Future<List<Capsule>> build() => _repo.fetchAll();

  Capsule? byId(int id) {
    for (final c in _capsules) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Seals [message] and [photos] until [unlockAt]. Photos are encrypted
  /// into the vault straight away, hidden until the capsule opens.
  Future<Capsule> seal({
    required String title,
    required String message,
    required DateTime unlockAt,
    List<XFile> photos = const [],
  }) async {
    final store = ref.read(mediaStoreProvider);
    final memories = ref.read(memoriesRepositoryProvider);
    final capsule = await _repo.insert(
      Capsule(
        title: title.trim(),
        message: message.trim(),
        unlockAt: unlockAt,
        createdAt: DateTime.now(),
      ),
    );

    var sealed = 0;
    for (final file in photos) {
      try {
        final stored = await store.importImage(await file.readAsBytes());
        final now = DateTime.now();
        await memories.insert(
          MemoryItem(
            fileId: stored.fileId,
            width: stored.width,
            height: stored.height,
            sizeBytes: stored.sizeBytes,
            createdAt: now,
            updatedAt: now,
          ),
          capsuleId: capsule.id,
        );
        sealed++;
      } on Object {
        // A photo that can't be read is skipped; the rest are sealed.
      } finally {
        await _deleteQuietly(file.path);
      }
    }
    await PickerCache.purge();

    final result = capsule.copyWith(photoCount: sealed);
    _set([..._capsules, result]);
    return result;
  }

  /// Opens a ready capsule. Its photos join Photos in a folder named
  /// after it, which is returned (null when it held no photos).
  Future<MemoryFolder?> open(Capsule capsule) async {
    final now = DateTime.now();
    if (capsule.stateAt(now) != CapsuleState.ready) return null;

    MemoryFolder? folder;
    if (capsule.photoCount > 0) {
      folder = await ref
          .read(memoryFoldersControllerProvider.notifier)
          .create(capsule.title);
      await ref
          .read(memoriesRepositoryProvider)
          .fileCapsulePhotos(capsule.id!, folderId: folder.id);
    }
    await _repo.markOpened(capsule.id!, now);
    // Opened capsules' photos show in Photos now.
    await ref.read(memoriesControllerProvider.notifier).reload();
    _replace(capsule.copyWith(openedAt: now));
    return folder;
  }

  /// Moves a capsule to Recently deleted. A sealed one takes its photos
  /// with it; an opened one only its message, since its photos are
  /// already in Photos.
  Future<void> delete(Capsule capsule) async {
    _set(_capsules.where((c) => c.id != capsule.id).toList());
    if (capsule.openedAt != null) {
      await ref
          .read(memoriesRepositoryProvider)
          .detachCapsulePhotos(capsule.id!);
    }
    await _repo.trash(capsule.id!);
    ref.invalidate(trashControllerProvider);
  }

  Future<void> restore(Capsule capsule) async {
    await _repo.untrash(capsule.id!);
    _set([..._capsules.where((c) => c.id != capsule.id), capsule]);
    ref.invalidate(trashControllerProvider);
  }

  void _replace(Capsule capsule) {
    _set([for (final c in _capsules) c.id == capsule.id ? capsule : c]);
  }

  void _set(List<Capsule> capsules) {
    capsules.sort((a, b) => a.unlockAt.compareTo(b.unlockAt));
    state = AsyncData(capsules);
  }

  static Future<void> _deleteQuietly(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Already gone, or not ours to delete.
    }
  }
}
