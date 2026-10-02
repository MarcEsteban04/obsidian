import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/secure_clipboard.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/vault_island.dart';
import '../application/wallet_controller.dart';
import '../domain/wallet_card.dart';
import 'widgets/card_kind_icon.dart';

/// User actions on a wallet card, shared by the wallet, card and editor.
abstract final class CardActions {
  /// Card numbers are secrets, so copies clear themselves from the
  /// clipboard after [SecureClipboard.clearAfter].
  static Future<void> copy(String text, {String label = 'Copied'}) async {
    HapticFeedback.selectionClick();
    await SecureClipboard.copySecret(text);
    VaultIsland.show(
      '$label · clears in ${SecureClipboard.clearAfter.inSeconds}s',
    );
  }

  static Future<bool> confirmDelete(BuildContext context, WalletCard card) {
    return ConfirmSheet.show(
      context,
      title: 'Delete this card?',
      message: card.photos.isEmpty
          ? 'It disappears from your wallet.'
          : 'It disappears from your wallet, photos included.',
      undoable: true,
      preview: ConfirmPreview(
        leading: ConfirmIconTile(icon: CardKindIcon.of(card.kind)),
        title: card.title,
        subtitle: card.maskedNumber.isEmpty
            ? card.kind.label
            : '${card.kind.label} · ${card.maskedNumber}',
      ),
    );
  }

  /// Asks first, then deletes with a short undo. Returns whether it was
  /// deleted.
  static Future<bool> delete(
    BuildContext context,
    WidgetRef ref,
    WalletCard card,
  ) async {
    final controller = ref.read(walletControllerProvider.notifier);
    if (!await confirmDelete(context, card)) return false;
    controller.delete(card);
    VaultIsland.show(
      'Card deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(card),
    );
    return true;
  }
}
