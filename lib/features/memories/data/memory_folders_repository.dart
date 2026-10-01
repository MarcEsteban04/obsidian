import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/memory_folder.dart';

final memoryFoldersRepositoryProvider = Provider<MemoryFoldersRepository>(
  (ref) => MemoryFoldersRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `memory_folders` table.
class MemoryFoldersRepository {
  MemoryFoldersRepository(this._db);

  final Database _db;

  static const _table = 'memory_folders';

  Future<List<MemoryFolder>> fetchAll() async {
    final rows = await _db.query(_table, orderBy: 'name COLLATE NOCASE');
    return rows.map(_fromRow).toList();
  }

  Future<MemoryFolder> insert(MemoryFolder folder) async {
    final id = await _db.insert(_table, _toRow(folder));
    return folder.copyWith(id: id);
  }

  Future<void> update(MemoryFolder folder) async {
    await _db.update(
      _table,
      _toRow(folder),
      where: 'id = ?',
      whereArgs: [folder.id],
    );
  }

  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(MemoryFolder f) => {
    if (f.id != null) 'id': f.id,
    'name': f.name,
    'created_at': f.createdAt.millisecondsSinceEpoch,
    'updated_at': f.updatedAt.millisecondsSinceEpoch,
  };

  static MemoryFolder _fromRow(Map<String, Object?> row) {
    DateTime time(String column) =>
        DateTime.fromMillisecondsSinceEpoch(row[column]! as int);
    return MemoryFolder(
      id: row['id']! as int,
      name: row['name']! as String,
      createdAt: time('created_at'),
      updatedAt: time('updated_at'),
    );
  }
}
