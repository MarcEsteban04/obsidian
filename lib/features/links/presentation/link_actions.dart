import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/external_url.dart';
import '../../../core/widgets/vault_snack_bar.dart';
import '../application/links_controller.dart';
import '../domain/link_item.dart';

/// User actions on a link, shared by the list, details sheet and editor.
abstract final class LinkActions {
  static Future<void> open(BuildContext context, LinkItem link) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await ExternalUrl.open(link.url)) {
      showVaultSnackBar(messenger, "Couldn't open this link");
    }
  }

  /// Pass `notify: false` where the caller confirms in place instead
  /// (snackbars are hidden behind open sheets).
  static Future<void> copy(
    BuildContext context,
    LinkItem link, {
    bool notify = true,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: link.url));
    if (notify) showVaultSnackBar(messenger, 'Link copied');
  }

  /// Deletes right away and offers an undo, instead of a confirm dialog.
  static void delete(BuildContext context, WidgetRef ref, LinkItem link) {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(linksControllerProvider.notifier);
    HapticFeedback.mediumImpact();
    controller.delete(link);
    showVaultSnackBar(
      messenger,
      'Link deleted',
      actionLabel: 'Undo',
      onAction: () => controller.restore(link),
    );
  }
}
