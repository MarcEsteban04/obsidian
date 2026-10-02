import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/trash.dart';
import '../domain/password_entry.dart';

final passwordsRepositoryProvider = Provider<PasswordsRepository>(
  (ref) => PasswordsRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `passwords` table.
class PasswordsRepository {
  PasswordsRepository(this._db);

  final Database _db;

  static const _table = 'passwords';

  Future<List<PasswordEntry>> fetchAll() async {
    final rows = await _db.query(
      _table,
      where: Trash.live,
      orderBy: 'title COLLATE NOCASE',
    );
    return rows.map(_fromRow).toList();
  }

  /// What's in Recently deleted, with when each was deleted.
  Future<List<(PasswordEntry, DateTime)>> fetchDeleted() async {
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

  /// Inserts [entry], keeping its id if it has one (used to undo a delete).
  Future<PasswordEntry> insert(PasswordEntry entry) async {
    final id = await _db.insert(_table, _toRow(entry));
    return entry.copyWith(id: id);
  }

  Future<void> update(PasswordEntry entry) async {
    await _db.update(
      _table,
      _toRow(entry),
      where: 'id = ?',
      whereArgs: [entry.id],
    );
  }

  /// Erases a row for good.
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(PasswordEntry e) => {
    if (e.id != null) 'id': e.id,
    'title': e.title,
    'username': e.username,
    'password': e.password,
    'website': e.website,
    'note': e.note,
    'is_favorite': e.isFavorite ? 1 : 0,
    'created_at': e.createdAt.millisecondsSinceEpoch,
    'updated_at': e.updatedAt.millisecondsSinceEpoch,
    'password_changed_at': e.passwordChangedAt.millisecondsSinceEpoch,
  };

  static PasswordEntry _fromRow(Map<String, Object?> row) {
    DateTime time(String column) =>
        DateTime.fromMillisecondsSinceEpoch(row[column]! as int);
    return PasswordEntry(
      id: row['id']! as int,
      title: row['title']! as String,
      username: row['username']! as String,
      password: row['password']! as String,
      website: row['website']! as String,
      note: row['note']! as String,
      isFavorite: row['is_favorite'] == 1,
      createdAt: time('created_at'),
      updatedAt: time('updated_at'),
      passwordChangedAt: time('password_changed_at'),
    );
  }
}
