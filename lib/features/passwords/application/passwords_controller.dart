import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/url_utils.dart';
import '../../trash/application/trash_controller.dart';
import '../data/passwords_repository.dart';
import '../domain/password_entry.dart';

final passwordsControllerProvider =
    AsyncNotifierProvider<PasswordsController, List<PasswordEntry>>(
      PasswordsController.new,
    );

/// All saved logins, alphabetical. Writes go to SQLite, then update the
/// in-memory list so the UI never waits on a full reload.
class PasswordsController extends AsyncNotifier<List<PasswordEntry>> {
  PasswordsRepository get _repo => ref.read(passwordsRepositoryProvider);

  List<PasswordEntry> get _entries => state.value ?? const [];

  @override
  Future<List<PasswordEntry>> build() => _repo.fetchAll();

  PasswordEntry? byId(int id) {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  /// Creates a login, or updates it when [existing] is given.
  Future<PasswordEntry> save({
    PasswordEntry? existing,
    required String title,
    required String username,
    required String password,
    required String website,
    required String note,
    required bool isFavorite,
  }) async {
    final now = DateTime.now();
    final cleanWebsite = website.trim().isEmpty
        ? ''
        : UrlUtils.normalize(website);

    if (existing == null) {
      final created = await _repo.insert(
        PasswordEntry(
          title: title.trim(),
          username: username.trim(),
          password: password,
          website: cleanWebsite,
          note: note.trim(),
          isFavorite: isFavorite,
          createdAt: now,
          updatedAt: now,
          passwordChangedAt: now,
        ),
      );
      _set([..._entries, created]);
      return created;
    }

    final updated = existing.copyWith(
      title: title.trim(),
      username: username.trim(),
      password: password,
      website: cleanWebsite,
      note: note.trim(),
      isFavorite: isFavorite,
      updatedAt: now,
      passwordChangedAt: password == existing.password
          ? existing.passwordChangedAt
          : now,
    );
    await _repo.update(updated);
    _replace(updated);
    return updated;
  }

  Future<void> toggleFavorite(PasswordEntry entry) async {
    final updated = entry.copyWith(isFavorite: !entry.isFavorite);
    await _repo.update(updated);
    _replace(updated);
  }

  Future<void> delete(PasswordEntry entry) async {
    // Drop it from the list first so a swipe-dismissed card vanishes at once.
    _set(_entries.where((e) => e.id != entry.id).toList());
    await _repo.trash(entry.id!);
    ref.invalidate(trashControllerProvider);
  }

  /// Brings a login back from Recently deleted (also the Undo).
  Future<void> restore(PasswordEntry entry) async {
    await _repo.untrash(entry.id!);
    _set([..._entries.where((e) => e.id != entry.id), entry]);
    ref.invalidate(trashControllerProvider);
  }

  void _replace(PasswordEntry entry) {
    _set([for (final e in _entries) e.id == entry.id ? entry : e]);
  }

  void _set(List<PasswordEntry> entries) {
    entries.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
    state = AsyncData(entries);
  }
}
