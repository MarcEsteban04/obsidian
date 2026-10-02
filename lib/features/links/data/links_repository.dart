import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/trash.dart';
import '../domain/link_item.dart';

final linksRepositoryProvider = Provider<LinksRepository>(
  (ref) => LinksRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `links` table.
class LinksRepository {
  LinksRepository(this._db);

  final Database _db;

  static const _table = 'links';

  Future<List<LinkItem>> fetchAll() async {
    final rows = await _db.query(
      _table,
      where: Trash.live,
      orderBy: 'created_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  /// What's in Recently deleted, with when each was deleted.
  Future<List<(LinkItem, DateTime)>> fetchDeleted() async {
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

  /// Inserts [link], keeping its id if it has one (used to undo a delete).
  Future<LinkItem> insert(LinkItem link) async {
    final id = await _db.insert(_table, _toRow(link));
    return link.copyWith(id: id);
  }

  Future<void> update(LinkItem link) async {
    await _db.update(
      _table,
      _toRow(link),
      where: 'id = ?',
      whereArgs: [link.id],
    );
  }

  /// Erases a row for good.
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(LinkItem link) => {
    if (link.id != null) 'id': link.id,
    'url': link.url,
    'title': link.title,
    'note': link.note,
    'is_favorite': link.isFavorite ? 1 : 0,
    'created_at': link.createdAt.millisecondsSinceEpoch,
    'updated_at': link.updatedAt.millisecondsSinceEpoch,
  };

  static LinkItem _fromRow(Map<String, Object?> row) => LinkItem(
    id: row['id']! as int,
    url: row['url']! as String,
    title: row['title']! as String,
    note: row['note']! as String,
    isFavorite: row['is_favorite'] == 1,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at']! as int),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at']! as int),
  );
}
