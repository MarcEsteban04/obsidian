import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/secure_clipboard.dart';
import '../../../core/utils/external_url.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../application/passwords_controller.dart';
import '../domain/password_entry.dart';

/// User actions on a login, shared by the list, details sheet and editor.
abstract final class PasswordActions {
  /// Pass `notify: false` where the caller confirms in place instead
  /// (snackbars are hidden behind open sheets).
  static Future<void> copyPassword(
    BuildContext context,
    PasswordEntry entry, {
    bool notify = true,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    await SecureClipboard.copySecret(entry.password);
    if (!notify) return;
    showVaultSnackBar(
      messenger,
      'Password copied · clears in '
      '${SecureClipboard.clearAfter.inSeconds}s',
    );
  }

  static Future<void> copyUsername(
    BuildContext context,
    PasswordEntry entry, {
    bool notify = true,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: entry.username));
    if (notify) showVaultSnackBar(messenger, 'Username copied');
  }

  static Future<void> openWebsite(
    BuildContext context,
    PasswordEntry entry,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await ExternalUrl.open(entry.website)) {
      showVaultSnackBar(messenger, "Couldn't open this website");
    }
  }

  /// Deletes right away and offers an undo, instead of a confirm dialog.
  static void delete(BuildContext context, WidgetRef ref, PasswordEntry entry) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(passwordsControllerProvider.notifier);
    HapticFeedback.mediumImpact();
    controller.delete(entry);
    showVaultSnackBar(
      messenger,
      'Password deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(entry),
    );
  }
}
