import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/trash.dart';
import '../domain/capsule.dart';

final capsulesRepositoryProvider = Provider<CapsulesRepository>(
  (ref) => CapsulesRepository(ref.watch(appDatabaseProvider)),
);

/// The `capsules` table; each row's photos are `memories` with its
/// capsule_id.
class CapsulesRepository {
  CapsulesRepository(this._db);

  final Database _db;

  static const _table = 'capsules';

  /// Photo count per capsule, joined in.
  static const _select = '''
    SELECT c.*, (SELECT COUNT(*) FROM memories m WHERE m.capsule_id = c.id
      AND m.deleted_at IS NULL)
      AS photo_count
    FROM capsules c
  ''';

  Future<List<Capsule>> fetchAll() async {
    final rows = await _db.rawQuery(
      '$_select WHERE c.${Trash.live} ORDER BY c.unlock_at',
    );
    return rows.map(_fromRow).toList();
  }

  Future<List<(Capsule, DateTime)>> fetchDeleted() async {
    final rows = await _db.rawQuery(
      '$_select WHERE c.${Trash.deleted} ORDER BY c.deleted_at DESC',
    );
    return [for (final r in rows) (_fromRow(r), Trash.deletedAt(r)!)];
  }

  Future<Capsule> insert(Capsule capsule) async {
    final id = await _db.insert(_table, {
      'title': capsule.title,
      'message': capsule.message,
      'unlock_at': capsule.unlockAt.millisecondsSinceEpoch,
      'created_at': capsule.createdAt.millisecondsSinceEpoch,
    });
    return capsule.copyWith(id: id);
  }

  Future<void> markOpened(int id, DateTime at) async {
    await _db.update(
      _table,
      {'opened_at': at.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> trash(int id) =>
      Trash.mark(_db, _table, [id], at: DateTime.now());

  Future<void> untrash(int id) => Trash.mark(_db, _table, [id], at: null);

  /// Erases the capsule row; its photos are removed by the caller.
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Capsule _fromRow(Map<String, Object?> row) {
    DateTime? time(String column) {
      final ms = row[column] as int?;
      return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    }

    return Capsule(
      id: row['id']! as int,
      title: row['title']! as String,
      message: row['message']! as String,
      unlockAt: time('unlock_at')!,
      createdAt: time('created_at')!,
      openedAt: time('opened_at'),
      photoCount: (row['photo_count'] as int?) ?? 0,
    );
  }
}
