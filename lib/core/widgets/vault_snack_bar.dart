import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// How long an Undo stays offered. Anything that finalises a delete must
/// wait at least this long (see `MemoriesController`).
const undoWindow = Duration(seconds: 5);

/// Shows a floating snackbar that clears the floating nav bar.
///
/// Takes the messenger rather than a context so callers can grab it before
/// navigating away and still show feedback afterwards.
void showVaultSnackBar(
  ScaffoldMessengerState messenger,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.navClearance - 24,
        ),
        // Snackbars with an action persist by default; an Undo must expire
        // so it can't outlive the thing it would undo.
        duration: actionLabel == null ? const Duration(seconds: 3) : undoWindow,
        persist: false,
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );
}
