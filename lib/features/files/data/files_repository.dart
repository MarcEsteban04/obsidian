import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/trash.dart';
import '../domain/vault_file.dart';

final filesRepositoryProvider = Provider<FilesRepository>(
  (ref) => FilesRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `files` table. The bytes live encrypted in the media store.
class FilesRepository {
  FilesRepository(this._db);

  final Database _db;

  static const _table = 'files';

  Future<List<VaultFile>> fetchAll() async {
    final rows = await _db.query(
      _table,
      where: Trash.live,
      orderBy: 'created_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  /// What's in Recently deleted, with when each was deleted.
  Future<List<(VaultFile, DateTime)>> fetchDeleted() async {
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

  Future<VaultFile> insert(VaultFile file) async {
    final id = await _db.insert(_table, _toRow(file));
    return file.copyWith(id: id);
  }

  Future<void> update(VaultFile file) async {
    await _db.update(
      _table,
      _toRow(file),
      where: 'id = ?',
      whereArgs: [file.id],
    );
  }

  /// Erases a row for good (its encrypted file is the caller's to delete).
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(VaultFile f) => {
    if (f.id != null) 'id': f.id,
    'file_id': f.fileId,
    'name': f.name,
    'size_bytes': f.sizeBytes,
    'note': f.note,
    'is_favorite': f.isFavorite ? 1 : 0,
    'created_at': f.createdAt.millisecondsSinceEpoch,
    'updated_at': f.updatedAt.millisecondsSinceEpoch,
  };

  static VaultFile _fromRow(Map<String, Object?> row) => VaultFile(
    id: row['id']! as int,
    fileId: row['file_id']! as String,
    name: row['name']! as String,
    sizeBytes: row['size_bytes']! as int,
    note: row['note']! as String,
    isFavorite: row['is_favorite'] == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
  );
}
