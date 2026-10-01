import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/secure_clipboard.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/vault_island.dart';
import '../application/notes_controller.dart';
import '../domain/note_item.dart';

/// User actions on a note, shared by the list, viewer and editor.
abstract final class NoteActions {
  /// Notes often hold secrets, so copies clear themselves from the
  /// clipboard after [SecureClipboard.clearAfter].
  static Future<void> copy(String text, {String label = 'Copied'}) async {
    HapticFeedback.selectionClick();
    await SecureClipboard.copySecret(text);
    VaultIsland.show(
      '$label · clears in ${SecureClipboard.clearAfter.inSeconds}s',
    );
  }

  static Future<bool> confirmDelete(BuildContext context, NoteItem note) {
    final lines = note.lines.length;
    return ConfirmSheet.show(
      context,
      title: 'Delete this note?',
      message: note.isSensitive
          ? 'It holds sensitive details. Make sure you have them elsewhere.'
          : 'It will be removed from your vault.',
      undoable: true,
      preview: ConfirmPreview(
        leading: ConfirmIconTile(
          icon: note.isSensitive
              ? Icons.lock_rounded
              : Icons.sticky_note_2_outlined,
        ),
        title: note.title,
        subtitle: '$lines ${lines == 1 ? 'line' : 'lines'}',
      ),
    );
  }

  /// Asks first (unless [confirmed], e.g. after a swipe already asked),
  /// then deletes with a short undo. Returns whether it was deleted.
  static Future<bool> delete(
    BuildContext context,
    WidgetRef ref,
    NoteItem note, {
    bool confirmed = false,
  }) async {
    final controller = ref.read(notesControllerProvider.notifier);
    if (!confirmed && !await confirmDelete(context, note)) return false;
    controller.delete(note);
    VaultIsland.show(
      'Note deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(note),
    );
    return true;
  }
}
