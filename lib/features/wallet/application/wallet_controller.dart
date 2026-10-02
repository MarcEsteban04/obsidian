import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/encrypted_media_store.dart';
import '../../trash/application/trash_controller.dart';
import '../data/wallet_repository.dart';
import '../domain/card_photo.dart';
import '../domain/wallet_card.dart';

final walletControllerProvider =
    AsyncNotifierProvider<WalletController, List<WalletCard>>(
      WalletController.new,
    );

/// Every card in the wallet, newest first.
class WalletController extends AsyncNotifier<List<WalletCard>> {
  WalletRepository get _repo => ref.read(walletRepositoryProvider);
  EncryptedMediaStore get _media => ref.read(mediaStoreProvider);

  List<WalletCard> get _cards => state.value ?? const [];

  @override
  Future<List<WalletCard>> build() => _repo.fetchAll();

  WalletCard? byId(int id) {
    for (final card in _cards) {
      if (card.id == id) return card;
    }
    return null;
  }

  /// Creates a card, or updates it when [existing] is given. New photos
  /// are encrypted now; ones the edit replaced or removed are deleted. A
  /// blank [title] falls back to the kind ("Passport").
  Future<WalletCard> save({
    WalletCard? existing,
    required CardKind kind,
    required String title,
    required String holder,
    required String number,
    required DateTime? expiresOn,
    required String details,
    required CardPhoto? front,
    required CardPhoto? back,
    required bool isFavorite,
  }) async {
    final now = DateTime.now();
    final frontId = await _stored(front);
    final backId = await _stored(back);
    final cleanTitle = title.trim().isEmpty ? kind.label : title.trim();

    final WalletCard saved;
    if (existing == null) {
      saved = await _repo.insert(
        WalletCard(
          kind: kind,
          title: cleanTitle,
          holder: holder.trim(),
          number: number.trim(),
          expiresOn: expiresOn,
          details: details.trimRight(),
          frontFileId: frontId,
          backFileId: backId,
          isFavorite: isFavorite,
          createdAt: now,
          updatedAt: now,
        ),
      );
      _set([saved, ..._cards]);
    } else {
      saved = existing.copyWith(
        kind: kind,
        title: cleanTitle,
        holder: holder.trim(),
        number: number.trim(),
        expiresOn: () => expiresOn,
        details: details.trimRight(),
        frontFileId: () => frontId,
        backFileId: () => backId,
        isFavorite: isFavorite,
        updatedAt: now,
      );
      await _repo.update(saved);
      _replace(saved);
      for (final old in existing.photos) {
        if (old != frontId && old != backId) await _media.delete(old);
      }
    }
    return saved;
  }

  Future<String?> _stored(CardPhoto? photo) async => switch (photo) {
    null => null,
    SavedCardPhoto(:final fileId) => fileId,
    PickedCardPhoto(:final bytes) => (await _media.importImage(bytes)).fileId,
  };

  Future<void> toggleFavorite(WalletCard card) async {
    final updated = card.copyWith(isFavorite: !card.isFavorite);
    await _repo.update(updated);
    _replace(updated);
  }

  /// Moves a card to Recently deleted; its photos stay until it's erased
  /// for good there.
  Future<void> delete(WalletCard card) async {
    _set(_cards.where((c) => c.id != card.id).toList());
    await _repo.trash(card.id!);
    ref.invalidate(trashControllerProvider);
  }

  /// Brings a card back from Recently deleted (also the Undo).
  Future<void> restore(WalletCard card) async {
    await _repo.untrash(card.id!);
    _set([..._cards.where((c) => c.id != card.id), card]);
    ref.invalidate(trashControllerProvider);
  }

  void _replace(WalletCard card) {
    _set([for (final c in _cards) c.id == card.id ? card : c]);
  }

  void _set(List<WalletCard> cards) {
    cards.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = AsyncData(cards);
  }
}
