import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/secure_clipboard.dart';
import '../../../core/utils/external_url.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/letter_avatar.dart';
import '../../../core/widgets/vault_island.dart';
import '../application/passwords_controller.dart';
import '../domain/password_entry.dart';

/// User actions on a login, shared by the list, details sheet and editor.
abstract final class PasswordActions {
  /// Pass `notify: false` where the caller confirms in place instead
  /// (e.g. a sheet that ticks its own copy button).
  static Future<void> copyPassword(
    BuildContext context,
    PasswordEntry entry, {
    bool notify = true,
  }) async {
    await SecureClipboard.copySecret(entry.password);
    if (!notify) return;
    VaultIsland.show(
      'Password copied · clears in '
      '${SecureClipboard.clearAfter.inSeconds}s',
    );
  }

  static Future<void> copyUsername(
    BuildContext context,
    PasswordEntry entry, {
    bool notify = true,
  }) async {
    await Clipboard.setData(ClipboardData(text: entry.username));
    if (notify) VaultIsland.show('Username copied');
  }

  static Future<void> openWebsite(
    BuildContext context,
    PasswordEntry entry,
  ) async {
    if (!await ExternalUrl.open(entry.website)) {
      VaultIsland.show("Couldn't open this website");
    }
  }

  static Future<bool> confirmDelete(
    BuildContext context,
    PasswordEntry entry,
  ) => ConfirmSheet.show(
    context,
    title: 'Delete this login?',
    message: 'The saved password is gone for good once the undo runs out.',
    undoable: true,
    preview: ConfirmPreview(
      leading: LetterAvatar(
        text: entry.host.isEmpty ? entry.title : entry.host,
        size: 44,
      ),
      title: entry.title,
      subtitle: entry.username.isEmpty ? entry.host : entry.username,
    ),
  );

  /// Asks first (unless [confirmed], e.g. after a swipe already asked),
  /// then deletes with a short undo. Returns whether it was deleted.
  static Future<bool> delete(
    BuildContext context,
    WidgetRef ref,
    PasswordEntry entry, {
    bool confirmed = false,
  }) async {
    final controller = ref.read(passwordsControllerProvider.notifier);
    if (!confirmed && !await confirmDelete(context, entry)) return false;
    controller.delete(entry);
    VaultIsland.show(
      'Password deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(entry),
    );
    return true;
  }
}
