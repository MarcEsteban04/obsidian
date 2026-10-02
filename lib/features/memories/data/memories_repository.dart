import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/trash.dart';
import '../domain/memory_item.dart';

final memoriesRepositoryProvider = Provider<MemoriesRepository>(
  (ref) => MemoriesRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `memories` table.
class MemoriesRepository {
  MemoriesRepository(this._db);

  final Database _db;

  static const _table = 'memories';

  /// Belongs in Photos: not part of a capsule, or part of one that has
  /// been opened (those photos stay linked so the capsule can show them).
  static const _inPhotos =
      '(capsule_id IS NULL OR capsule_id IN '
      '(SELECT id FROM capsules WHERE opened_at IS NOT NULL '
      'AND deleted_at IS NULL))';

  Future<List<MemoryItem>> fetchAll() async {
    final rows = await _db.query(
      _table,
      where: '${Trash.live} AND $_inPhotos',
      orderBy: 'created_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  /// Every file the database still points at (live, deleted or in a
  /// capsule), so orphan cleanup never touches one of them.
  Future<Set<String>> allFileIds() async {
    final rows = await _db.query(_table, columns: ['file_id']);
    return {for (final r in rows) r['file_id']! as String};
  }

  /// Photos deleted from Photos (a sealed capsule's photos go with it).
  Future<List<(MemoryItem, DateTime)>> fetchDeleted() async {
    final rows = await _db.query(
      _table,
      where: '${Trash.deleted} AND $_inPhotos',
      orderBy: 'deleted_at DESC',
    );
    return [for (final r in rows) (_fromRow(r), Trash.deletedAt(r)!)];
  }

  Future<void> trashAll(List<int> ids) =>
      Trash.mark(_db, _table, ids, at: DateTime.now());

  Future<void> untrashAll(List<int> ids) =>
      Trash.mark(_db, _table, ids, at: null);

  /// Inserts [item], sealed in capsule [capsuleId] when given.
  Future<MemoryItem> insert(MemoryItem item, {int? capsuleId}) async {
    final id = await _db.insert(_table, {
      ..._toRow(item),
      'capsule_id': ?capsuleId,
    });
    return item.copyWith(id: id);
  }

  /// A capsule's photos; [includeDeleted] for erasing it completely.
  Future<List<MemoryItem>> fetchCapsulePhotos(
    int capsuleId, {
    bool includeDeleted = false,
  }) async {
    final rows = await _db.query(
      _table,
      where: includeDeleted
          ? 'capsule_id = ?'
          : 'capsule_id = ? AND ${Trash.live}',
      whereArgs: [capsuleId],
      orderBy: 'created_at',
    );
    return rows.map(_fromRow).toList();
  }

  /// Opening a capsule: its photos (shown in Photos from now on) are filed
  /// in [folderId].
  Future<void> fileCapsulePhotos(int capsuleId, {int? folderId}) async {
    await _db.update(
      _table,
      {'folder_id': folderId},
      where: 'capsule_id = ?',
      whereArgs: [capsuleId],
    );
  }

  /// Unlinks photos from a capsule, so deleting an opened capsule's
  /// message never takes photos that are already in Photos.
  Future<void> detachCapsulePhotos(int capsuleId) async {
    await _db.update(
      _table,
      {'capsule_id': null},
      where: 'capsule_id = ?',
      whereArgs: [capsuleId],
    );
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
