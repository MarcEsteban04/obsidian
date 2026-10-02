import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/encrypted_media_store.dart';
import '../../trash/application/trash_controller.dart';
import '../data/files_repository.dart';
import '../domain/vault_file.dart';

final filesControllerProvider =
    AsyncNotifierProvider<FilesController, List<VaultFile>>(
      FilesController.new,
    );

/// A file picked to add to the vault.
typedef PickedFile = ({String name, Uint8List bytes});

/// What happened when files were added.
typedef AddResult = ({int added, int tooBig, int failed});

/// Every file in the vault, newest first.
class FilesController extends AsyncNotifier<List<VaultFile>> {
  FilesRepository get _repo => ref.read(filesRepositoryProvider);
  EncryptedMediaStore get _store => ref.read(mediaStoreProvider);

  List<VaultFile> get _files => state.value ?? const [];

  /// Backups hold the whole vault in memory, so very large files are
  /// better kept elsewhere.
  static const maxBytes = 50 * 1024 * 1024;

  @override
  Future<List<VaultFile>> build() => _repo.fetchAll();

  VaultFile? byId(int id) {
    for (final file in _files) {
      if (file.id == id) return file;
    }
    return null;
  }

  /// Encrypts each of [picked] into the vault.
  Future<AddResult> add(List<PickedFile> picked) async {
    var added = 0, tooBig = 0, failed = 0;
    for (final file in picked) {
      if (file.bytes.length > maxBytes) {
        tooBig++;
        continue;
      }
      try {
        final fileId = await _store.importFile(file.bytes);
        final now = DateTime.now();
        final saved = await _repo.insert(
          VaultFile(
            fileId: fileId,
            name: file.name,
            sizeBytes: file.bytes.length,
            createdAt: now,
            updatedAt: now,
          ),
        );
        _set([saved, ..._files]);
        added++;
      } on Object {
        failed++;
      }
    }
    return (added: added, tooBig: tooBig, failed: failed);
  }

  /// The decrypted bytes, held in memory only.
  Future<Uint8List> bytesOf(VaultFile file) => _store.readFile(file.fileId);

  /// Renames (keeping the extension when the new name leaves it out) and
  /// updates the note.
  Future<VaultFile> edit(
    VaultFile file, {
    required String name,
    required String note,
  }) async {
    var clean = name.trim().isEmpty ? file.name : name.trim();
    final ext = file.extension;
    if (ext.isNotEmpty && VaultFile.extensionOf(clean) != ext) {
      clean = '$clean.$ext';
    }
    final updated = file.copyWith(
      name: clean,
      note: note.trim(),
      updatedAt: DateTime.now(),
    );
    await _repo.update(updated);
    _replace(updated);
    return updated;
  }

  Future<void> toggleFavorite(VaultFile file) async {
    final updated = file.copyWith(isFavorite: !file.isFavorite);
    await _repo.update(updated);
    _replace(updated);
  }

  /// Moves a file to Recently deleted; its bytes stay until it's erased
  /// for good there.
  Future<void> delete(VaultFile file) async {
    _set(_files.where((f) => f.id != file.id).toList());
    await _repo.trash(file.id!);
    ref.invalidate(trashControllerProvider);
  }

  /// Brings a file back from Recently deleted (also the Undo).
  Future<void> restore(VaultFile file) async {
    await _repo.untrash(file.id!);
    _set([..._files.where((f) => f.id != file.id), file]);
    ref.invalidate(trashControllerProvider);
  }

  void _replace(VaultFile file) {
    _set([for (final f in _files) f.id == file.id ? file : f]);
  }

  void _set(List<VaultFile> files) {
    files.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = AsyncData(files);
  }
}
