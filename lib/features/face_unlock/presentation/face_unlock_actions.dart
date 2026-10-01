import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/vault_snack_bar.dart';
import '../../auth/application/auth_controller.dart';
import 'face_enroll_screen.dart';

/// Turning Face unlock on (enrolls your face first) or off (forgets it).
abstract final class FaceUnlockActions {
  static Future<void> setEnabled(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final auth = ref.read(authControllerProvider.notifier);
    if (!enable) {
      await auth.setFaceUnlockEnabled(false);
      showVaultSnackBar(messenger, 'Face unlock off · your face was forgotten');
      return;
    }
    if (!await FaceEnrollScreen.show(context)) return;
    await auth.setFaceUnlockEnabled(true);
    showVaultSnackBar(messenger, 'Face unlock is on');
  }

  /// Scans the face again, replacing the old one (e.g. new glasses).
  static Future<void> rescan(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await FaceEnrollScreen.show(context)) {
      showVaultSnackBar(messenger, 'Face updated');
    }
  }
}
