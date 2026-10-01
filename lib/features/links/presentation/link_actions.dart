import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/external_url.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/letter_avatar.dart';
import '../../../core/widgets/vault_island.dart';
import '../application/links_controller.dart';
import '../domain/link_item.dart';

/// User actions on a link, shared by the list, details sheet and editor.
abstract final class LinkActions {
  static Future<void> open(BuildContext context, LinkItem link) async {
    if (!await ExternalUrl.open(link.url)) {
      VaultIsland.show("Couldn't open this link");
    }
  }

  /// Pass `notify: false` where the caller confirms in place instead
  /// (e.g. a sheet that ticks its own copy button).
  static Future<void> copy(
    BuildContext context,
    LinkItem link, {
    bool notify = true,
  }) async {
    await Clipboard.setData(ClipboardData(text: link.url));
    if (notify) VaultIsland.show('Link copied');
  }

  static Future<bool> confirmDelete(BuildContext context, LinkItem link) =>
      ConfirmSheet.show(
        context,
        title: 'Delete this link?',
        message: 'It will be removed from your vault.',
        undoable: true,
        preview: ConfirmPreview(
          leading: LetterAvatar(text: link.host, size: 44),
          title: link.title,
          subtitle: link.host,
        ),
      );

  /// Asks first (unless [confirmed], e.g. after a swipe already asked),
  /// then deletes with a short undo. Returns whether it was deleted.
  static Future<bool> delete(
    BuildContext context,
    WidgetRef ref,
    LinkItem link, {
    bool confirmed = false,
  }) async {
    final controller = ref.read(linksControllerProvider.notifier);
    if (!confirmed && !await confirmDelete(context, link)) return false;
    controller.delete(link);
    VaultIsland.show(
      'Link deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(link),
    );
    return true;
  }
}
