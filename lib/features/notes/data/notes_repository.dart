import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/trash.dart';
import '../domain/note_item.dart';

final notesRepositoryProvider = Provider<NotesRepository>(
  (ref) => NotesRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `notes` table.
class NotesRepository {
  NotesRepository(this._db);

  final Database _db;

  static const _table = 'notes';

  Future<List<NoteItem>> fetchAll() async {
    final rows = await _db.query(
      _table,
      where: Trash.live,
      orderBy: 'updated_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  /// What's in Recently deleted, with when each was deleted.
  Future<List<(NoteItem, DateTime)>> fetchDeleted() async {
    final rows = await _db.query(
      _table,
      where: Trash.deleted,
      orderBy: 'deleted_at DESC',
    );
    return [for (final r in rows) (_fromRow(r), Trash.deletedAt(r)!)];
  }

  /// Moves a row to Recently deleted.
  Future<void> trash(int id) =>
      Trash.mark(_db, _table, [id], at: DateTime.now());

  /// Brings a row back from Recently deleted.
  Future<void> untrash(int id) => Trash.mark(_db, _table, [id], at: null);

  /// Inserts [note], keeping its id if it has one (used to undo a delete).
  Future<NoteItem> insert(NoteItem note) async {
    final id = await _db.insert(_table, _toRow(note));
    return note.copyWith(id: id);
  }

  Future<void> update(NoteItem note) async {
    await _db.update(
      _table,
      _toRow(note),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  /// Erases a row for good.
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(NoteItem note) => {
    if (note.id != null) 'id': note.id,
    'title': note.title,
    'body': note.body,
    'is_sensitive': note.isSensitive ? 1 : 0,
    'is_favorite': note.isFavorite ? 1 : 0,
    'created_at': note.createdAt.millisecondsSinceEpoch,
    'updated_at': note.updatedAt.millisecondsSinceEpoch,
  };

  static NoteItem _fromRow(Map<String, Object?> row) => NoteItem(
    id: row['id']! as int,
    title: row['title']! as String,
    body: row['body']! as String,
    isSensitive: row['is_sensitive'] == 1,
    isFavorite: row['is_favorite'] == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
  );
}
