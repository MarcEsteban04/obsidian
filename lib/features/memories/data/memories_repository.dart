import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/memory_item.dart';

final memoriesRepositoryProvider = Provider<MemoriesRepository>(
  (ref) => MemoriesRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `memories` table.
class MemoriesRepository {
  MemoriesRepository(this._db);

  final Database _db;

  static const _table = 'memories';

  Future<List<MemoryItem>> fetchAll() async {
    final rows = await _db.query(_table, orderBy: 'created_at DESC');
    return rows.map(_fromRow).toList();
  }

  /// Inserts [item], keeping its id if it has one (used to undo a delete).
  Future<MemoryItem> insert(MemoryItem item) async {
    final id = await _db.insert(_table, _toRow(item));
    return item.copyWith(id: id);
  }

  Future<void> update(MemoryItem item) async {
    await _db.update(
      _table,
      _toRow(item),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Writes several edited photos in one transaction (bulk actions).
  Future<void> updateAll(List<MemoryItem> items) async {
    final batch = _db.batch();
    for (final item in items) {
      batch.update(_table, _toRow(item), where: 'id = ?', whereArgs: [item.id]);
    }
    await batch.commit(noResult: true);
  }

  Future<void> deleteAll(List<int> ids) async {
    if (ids.isEmpty) return;
    await _db.delete(
      _table,
      where: 'id IN (${List.filled(ids.length, '?').join(', ')})',
      whereArgs: ids,
    );
  }

  /// Moves every photo in [folderId] back to unsorted.
  Future<void> clearFolder(int folderId) async {
    await _db.update(
      _table,
      {'folder_id': null},
      where: 'folder_id = ?',
      whereArgs: [folderId],
    );
  }

  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(MemoryItem m) => {
    if (m.id != null) 'id': m.id,
    'file_id': m.fileId,
    'caption': m.caption,
    'is_favorite': m.isFavorite ? 1 : 0,
    'folder_id': m.folderId,
    'width': m.width,
    'height': m.height,
    'size_bytes': m.sizeBytes,
    'created_at': m.createdAt.millisecondsSinceEpoch,
    'updated_at': m.updatedAt.millisecondsSinceEpoch,
  };

  static MemoryItem _fromRow(Map<String, Object?> row) {
    DateTime time(String column) =>
        DateTime.fromMillisecondsSinceEpoch(row[column]! as int);
    return MemoryItem(
      id: row['id']! as int,
      fileId: row['file_id']! as String,
      caption: row['caption']! as String,
      isFavorite: row['is_favorite'] == 1,
      folderId: row['folder_id'] as int?,
      width: row['width']! as int,
      height: row['height']! as int,
      sizeBytes: row['size_bytes']! as int,
      createdAt: time('created_at'),
      updatedAt: time('updated_at'),
    );
  }
}
