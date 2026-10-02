import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/guardian_avatar.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auto_lock_options.dart';
import '../../backup/application/last_backup.dart';
import '../../face_unlock/presentation/face_unlock_actions.dart';
import '../../files/application/files_controller.dart';
import '../../links/application/links_controller.dart';
import '../../memories/application/memories_controller.dart';
import '../../memories/application/memory_folders_controller.dart';
import '../../notes/application/notes_controller.dart';
import '../../passwords/application/passwords_controller.dart';
import '../../trash/application/trash_controller.dart';
import '../../wallet/application/wallet_controller.dart';
import 'widgets/auto_lock_sheet.dart';
import 'widgets/settings_group.dart';

/// Security preferences, vault contents, and how the vault is protected.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static String _size(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String _count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';

  Future<void> _pickAutoLock(BuildContext context, WidgetRef ref) async {
    final current = ref.read(authControllerProvider).autoLockAfter;
    final chosen = await AutoLockSheet.show(context, current);
    if (chosen != null) {
      await ref.read(authControllerProvider.notifier).setAutoLockAfter(chosen);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final auth = ref.watch(authControllerProvider);
    final links = ref.watch(linksControllerProvider).value ?? const [];
    final passwords = ref.watch(passwordsControllerProvider).value ?? const [];
    final memories = ref.watch(memoriesControllerProvider).value ?? const [];
    final notes = ref.watch(notesControllerProvider).value ?? const [];
    final cards = ref.watch(walletControllerProvider).value ?? const [];
    final files = ref.watch(filesControllerProvider).value ?? const [];
    final trash = ref.watch(trashControllerProvider).value ?? const [];
    final folders =
        ref.watch(memoryFoldersControllerProvider).value?.length ?? 0;
    final photoBytes = memories.fold(0, (sum, m) => sum + m.sizeBytes);
    final lastBackup = ref.watch(lastBackupProvider).value;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  0,
                ),
                child: Row(
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Settings',
                        textAlign: TextAlign.center,
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 46),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: [
                    SettingsGroup(
                      title: 'Security',
                      children: [
                        SettingsTile(
                          icon: Icons.password_rounded,
                          title: 'Change PIN',
                          subtitle: 'Pick a new 6-digit PIN',
                          onTap: () => context.push(AppRoutes.changePin),
                        ),
                        SettingsTile(
                          icon: Icons.face_unlock_rounded,
                          title: 'Face unlock',
                          subtitle: auth.faceUnlockEnabled
                              ? 'On · tap to scan your face again'
                              : 'Unlock with a look, PIN as backup',
                          onTap: auth.faceUnlockEnabled
                              ? () => FaceUnlockActions.rescan(context)
                              : null,
                          trailing: Switch(
                            value: auth.faceUnlockEnabled,
                            onChanged: (on) =>
                                FaceUnlockActions.setEnabled(context, ref, on),
                          ),
                        ),
                        SettingsTile(
                          icon: Icons.timer_outlined,
                          title: 'Auto-lock',
                          subtitle: AutoLockOptions.label(auth.autoLockAfter),
                          onTap: () => _pickAutoLock(context, ref),
                        ),
                        SettingsTile(
                          icon: Icons.visibility_off_outlined,
                          title: 'Hide in app switcher',
                          subtitle: 'Blank preview; blocks screenshots',
                          trailing: Switch(
                            value: auth.hideInRecents,
                            onChanged: ref
                                .read(authControllerProvider.notifier)
                                .setHideInRecents,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl + 4),
                    SettingsGroup(
                      title: 'Your vault',
                      children: [
                        SettingsTile(
                          icon: Icons.link_rounded,
                          color: AppColors.ink,
                          title: 'Links',
                          subtitle: _count(links.length, 'link'),
                        ),
                        SettingsTile(
                          icon: Icons.photo_library_rounded,
                          color: AppColors.ink,
                          title: 'Photos',
                          subtitle: memories.isEmpty
                              ? 'No photos'
                              : [
                                  _count(memories.length, 'photo'),
                                  if (folders > 0) _count(folders, 'folder'),
                                  _size(photoBytes),
                                ].join(' · '),
                        ),
                        SettingsTile(
                          icon: Icons.key_rounded,
                          color: AppColors.ink,
                          title: 'Passwords',
                          subtitle: _count(passwords.length, 'login'),
                        ),
                        SettingsTile(
                          icon: Icons.sticky_note_2_rounded,
                          color: AppColors.ink,
                          title: 'Notes',
                          subtitle: _count(notes.length, 'note'),
                        ),
                        SettingsTile(
                          icon: Icons.folder_copy_rounded,
                          color: AppColors.ink,
                          title: 'Files',
                          subtitle: files.isEmpty
                              ? 'No files'
                              : '${_count(files.length, 'file')} · '
                                    '${_size(files.fold(0, (s, f) => s + f.sizeBytes))}',
                          onTap: () => context.push(AppRoutes.files),
                        ),
                        SettingsTile(
                          icon: Icons.wallet_rounded,
                          color: AppColors.ink,
                          title: 'Wallet',
                          subtitle: _count(cards.length, 'card'),
                          onTap: () => context.push(AppRoutes.wallet),
                        ),
                        SettingsTile(
                          icon: Icons.restore_from_trash_rounded,
                          color: AppColors.ink,
                          title: 'Recently deleted',
                          subtitle: trash.isEmpty
                              ? 'Empty'
                              : '${_count(trash.length, 'item')} · '
                                    'kept for 30 days',
                          onTap: () => context.push(AppRoutes.trash),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl + 4),
                    SettingsGroup(
                      title: 'Backup',
                      children: [
                        SettingsTile(
                          icon: Icons.cloud_download_outlined,
                          color: lastBackup == null
                              ? AppColors.ink
                              : AppColors.success,
                          title: 'Back up vault',
                          subtitle: lastBackup == null
                              ? 'Never backed up'
                              : 'Last backup ${RelativeDate.inline(lastBackup)}',
                          onTap: () => context.push(AppRoutes.backup),
                        ),
                        SettingsTile(
                          icon: Icons.settings_backup_restore_rounded,
                          color: AppColors.ink,
                          title: 'Restore from backup',
                          subtitle: 'Replace this vault with a backup file',
                          onTap: () => context.push(AppRoutes.restore),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl + 4),
                    const _ProtectionSummary(),
                    const SizedBox(height: AppSpacing.xl),
                    PrimaryButton(
                      label: 'Lock vault now',
                      icon: Icons.lock_outline_rounded,
                      onPressed: ref.read(authControllerProvider.notifier).lock,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Plain-language rundown of how the vault is protected.
class _ProtectionSummary extends StatelessWidget {
  const _ProtectionSummary();

  static const _items = [
    (
      icon: Icons.storage_rounded,
      title: 'Encrypted database',
      detail: 'Links and passwords live in SQLCipher, AES-256.',
    ),
    (
      icon: Icons.photo_rounded,
      title: 'Encrypted photos',
      detail: 'Each photo is sealed with AES-256-GCM on its own key.',
    ),
    (
      icon: Icons.password_rounded,
      title: 'Hashed PIN',
      detail: 'Never stored as typed; salted PBKDF2-SHA256.',
    ),
    (
      icon: Icons.phonelink_lock_rounded,
      title: 'Keys in hardware',
      detail: 'Encryption keys are held in the Android Keystore.',
    ),
    (
      icon: Icons.cloud_off_rounded,
      title: 'Offline by design',
      detail:
          'No internet permission, no accounts. Backups happen only when '
          'you make them, and they’re encrypted too.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: AppColors.inkGradient,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GuardianAvatar(size: 64, onDark: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How your vault is protected',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.onInk,
                      ),
                    ),
                    Text(
                      'Everything stays on this phone, locked.',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.onInkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final item in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(item.icon, size: 18, color: AppColors.onInk),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${item.title}. ',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.onInk,
                            ),
                          ),
                          TextSpan(text: item.detail),
                        ],
                      ),
                      style: text.bodySmall?.copyWith(
                        color: AppColors.onInkMuted,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
