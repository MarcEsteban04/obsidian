import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/secure_clipboard.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../application/notes_controller.dart';
import '../domain/note_item.dart';

/// User actions on a note, shared by the list, viewer and editor.
abstract final class NoteActions {
  /// Notes often hold secrets, so copies clear themselves from the
  /// clipboard after [SecureClipboard.clearAfter].
  static Future<void> copy(
    ScaffoldMessengerState messenger,
    String text, {
    String label = 'Copied',
  }) async {
    HapticFeedback.selectionClick();
    await SecureClipboard.copySecret(text);
    showVaultSnackBar(
      messenger,
      '$label · clears in ${SecureClipboard.clearAfter.inSeconds}s',
    );
  }

  /// Deletes right away and offers an undo, instead of a confirm dialog.
  static void delete(BuildContext context, WidgetRef ref, NoteItem note) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(notesControllerProvider.notifier);
    HapticFeedback.mediumImpact();
    controller.delete(note);
    showVaultSnackBar(
      messenger,
      'Note deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(note),
    );
  }
}
