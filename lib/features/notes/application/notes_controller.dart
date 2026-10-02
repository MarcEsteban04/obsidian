import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../trash/application/trash_controller.dart';
import '../data/notes_repository.dart';
import '../domain/note_item.dart';

final notesControllerProvider =
    AsyncNotifierProvider<NotesController, List<NoteItem>>(NotesController.new);

/// All secure notes, most recently edited first.
class NotesController extends AsyncNotifier<List<NoteItem>> {
  NotesRepository get _repo => ref.read(notesRepositoryProvider);

  List<NoteItem> get _notes => state.value ?? const [];

  @override
  Future<List<NoteItem>> build() => _repo.fetchAll();

  NoteItem? byId(int id) {
    for (final note in _notes) {
      if (note.id == id) return note;
    }
    return null;
  }

  /// Creates a note, or updates it when [existing] is given. A blank
  /// [title] falls back to the first line of the body.
  Future<NoteItem> save({
    NoteItem? existing,
    required String title,
    required String body,
    required bool isSensitive,
    required bool isFavorite,
  }) async {
    final now = DateTime.now();
    final cleanBody = body.trimRight();
    final cleanTitle = title.trim().isNotEmpty
        ? title.trim()
        : _firstLine(cleanBody);

    if (existing == null) {
      final created = await _repo.insert(
        NoteItem(
          title: cleanTitle,
          body: cleanBody,
          isSensitive: isSensitive,
          isFavorite: isFavorite,
          createdAt: now,
          updatedAt: now,
        ),
      );
      _set([created, ..._notes]);
      return created;
    }

    final updated = existing.copyWith(
      title: cleanTitle,
      body: cleanBody,
      isSensitive: isSensitive,
      isFavorite: isFavorite,
      updatedAt: now,
    );
    await _repo.update(updated);
    _replace(updated);
    return updated;
  }

  Future<void> toggleFavorite(NoteItem note) async {
    // Starring isn't an edit, so it keeps its place in the list.
    final updated = note.copyWith(isFavorite: !note.isFavorite);
    await _repo.update(updated);
    _replace(updated);
  }

  Future<void> delete(NoteItem note) async {
    _set(_notes.where((n) => n.id != note.id).toList());
    await _repo.trash(note.id!);
    ref.invalidate(trashControllerProvider);
  }

  /// Brings a note back from Recently deleted (also the Undo).
  Future<void> restore(NoteItem note) async {
    await _repo.untrash(note.id!);
    _set([..._notes.where((n) => n.id != note.id), note]);
    ref.invalidate(trashControllerProvider);
  }

  static String _firstLine(String body) {
    final line = body
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => '');
    if (line.isEmpty) return 'Untitled note';
    return line.length <= 48 ? line : '${line.substring(0, 47)}…';
  }

  void _replace(NoteItem note) {
    _set([for (final n in _notes) n.id == note.id ? note : n]);
  }

  void _set(List<NoteItem> notes) {
    notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    state = AsyncData(notes);
  }
}
