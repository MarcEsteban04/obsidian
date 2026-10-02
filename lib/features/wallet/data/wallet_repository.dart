import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/trash.dart';
import '../domain/wallet_card.dart';

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => WalletRepository(ref.watch(appDatabaseProvider)),
);

/// CRUD for the `cards` table. Card photos live in the media store; only
/// their file ids are kept here.
class WalletRepository {
  WalletRepository(this._db);

  final Database _db;

  static const _table = 'cards';

  Future<List<WalletCard>> fetchAll() async {
    final rows = await _db.query(
      _table,
      where: Trash.live,
      orderBy: 'created_at DESC',
    );
    return rows.map(_fromRow).toList();
  }

  /// What's in Recently deleted, with when each was deleted.
  Future<List<(WalletCard, DateTime)>> fetchDeleted() async {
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

  Future<WalletCard> insert(WalletCard card) async {
    final id = await _db.insert(_table, _toRow(card));
    return card.copyWith(id: id);
  }

  Future<void> update(WalletCard card) async {
    await _db.update(
      _table,
      _toRow(card),
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  /// Erases a row for good (its photo files are the caller's to delete).
  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(WalletCard c) => {
    if (c.id != null) 'id': c.id,
    'kind': c.kind.name,
    'title': c.title,
    'holder': c.holder,
    'number': c.number,
    'expires_on': c.expiresOn?.millisecondsSinceEpoch,
    'details': c.details,
    'front_file_id': c.frontFileId,
    'back_file_id': c.backFileId,
    'is_favorite': c.isFavorite ? 1 : 0,
    'created_at': c.createdAt.millisecondsSinceEpoch,
    'updated_at': c.updatedAt.millisecondsSinceEpoch,
  };

  static WalletCard _fromRow(Map<String, Object?> row) {
    DateTime? time(String column) {
      final ms = row[column] as int?;
      return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    }

    return WalletCard(
      id: row['id']! as int,
      kind: CardKind.parse(row['kind'] as String?),
      title: row['title']! as String,
      holder: row['holder']! as String,
      number: row['number']! as String,
      expiresOn: time('expires_on'),
      details: row['details']! as String,
      frontFileId: row['front_file_id'] as String?,
      backFileId: row['back_file_id'] as String?,
      isFavorite: row['is_favorite'] == 1,
      createdAt: time('created_at')!,
      updatedAt: time('updated_at')!,
    );
  }
}
