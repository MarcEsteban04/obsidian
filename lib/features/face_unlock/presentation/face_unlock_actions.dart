import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/vault_island.dart';
import '../../auth/application/auth_controller.dart';
import 'face_enroll_screen.dart';

/// Turning Face unlock on (enrolls your face first) or off (forgets it).
abstract final class FaceUnlockActions {
  static Future<void> setEnabled(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final auth = ref.read(authControllerProvider.notifier);
    if (!enable) {
      final confirmed = await ConfirmSheet.show(
        context,
        title: 'Turn off Face unlock?',
        message:
            'Your face scan is erased from this phone. You can set it up '
            'again any time.',
        icon: Icons.face_retouching_off_rounded,
        confirmLabel: 'Turn off',
      );
      if (!confirmed) return;
      await auth.setFaceUnlockEnabled(false);
      VaultIsland.show('Face unlock off · your face was forgotten');
      return;
    }
    if (!await FaceEnrollScreen.show(context)) return;
    await auth.setFaceUnlockEnabled(true);
    VaultIsland.show('Face unlock is on');
  }

  /// Scans the face again, replacing the old one (e.g. new glasses).
  static Future<void> rescan(BuildContext context) async {
    if (await FaceEnrollScreen.show(context)) {
      VaultIsland.show('Face updated');
    }
  }
}
