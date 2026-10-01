import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/memories_repository.dart';
import '../data/memory_folders_repository.dart';
import '../domain/memory_folder.dart';
import 'memories_controller.dart';

final memoryFoldersControllerProvider =
    AsyncNotifierProvider<MemoryFoldersController, List<MemoryFolder>>(
      MemoryFoldersController.new,
    );

/// Folders for organising memories, alphabetical.
class MemoryFoldersController extends AsyncNotifier<List<MemoryFolder>> {
  MemoryFoldersRepository get _repo =>
      ref.read(memoryFoldersRepositoryProvider);

  List<MemoryFolder> get _folders => state.value ?? const [];

  @override
  Future<List<MemoryFolder>> build() => _repo.fetchAll();

  MemoryFolder? byId(int id) {
    for (final f in _folders) {
      if (f.id == id) return f;
    }
    return null;
  }

  Future<MemoryFolder> create(String name) async {
    final now = DateTime.now();
    final folder = await _repo.insert(
      MemoryFolder(name: name.trim(), createdAt: now, updatedAt: now),
    );
    _set([..._folders, folder]);
    return folder;
  }

  Future<void> rename(MemoryFolder folder, String name) async {
    final updated = folder.copyWith(
      name: name.trim(),
      updatedAt: DateTime.now(),
    );
    await _repo.update(updated);
    _set([for (final f in _folders) f.id == folder.id ? updated : f]);
  }

  /// Deletes the folder; its photos stay in the vault, unsorted.
  Future<void> delete(MemoryFolder folder) async {
    _set(_folders.where((f) => f.id != folder.id).toList());
    await ref.read(memoriesRepositoryProvider).clearFolder(folder.id!);
    await _repo.delete(folder.id!);
    ref.read(memoriesControllerProvider.notifier).forgetFolder(folder.id!);
  }

  void _set(List<MemoryFolder> folders) {
    folders.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    state = AsyncData(folders);
  }
}
