import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/backup/backup_codec.dart';
import '../../../core/security/lock_suspension.dart';
import '../../../core/storage/picker_cache.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/callout.dart';
import '../../../core/widgets/flow_scaffold.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/vault_island.dart';
import '../../files/application/files_controller.dart';
import '../../links/application/links_controller.dart';
import '../../memories/application/memories_controller.dart';
import '../../memories/application/memory_folders_controller.dart';
import '../../memories/application/memory_images.dart';
import '../../notes/application/notes_controller.dart';
import '../../passwords/application/passwords_controller.dart';
import '../../trash/application/trash_controller.dart';
import '../../wallet/application/wallet_controller.dart';
import '../data/backup_service.dart';

enum _Phase { pick, unlock, review, restoring }

/// Restores the vault from a backup file, replacing what's there now.
class RestoreScreen extends ConsumerStatefulWidget {
  const RestoreScreen({super.key});

  @override
  ConsumerState<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends ConsumerState<RestoreScreen> {
  final _password = TextEditingController();
  _Phase _phase = _Phase.pick;
  Uint8List? _file;
  String? _fileName;
  BackupContents? _contents;
  String? _error;
  bool _busy = false;
  bool _obscured = true;
  (int, int) _progress = (0, 0);

  @override
  void initState() {
    super.initState();
    _password.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() => _error = null);
    final files = await LockSuspension.during(
      () => FilePicker.pickFiles(dialogTitle: 'Choose an Obsidian backup'),
    );
    if (files.isEmpty || !mounted) return;

    setState(() => _busy = true);
    try {
      final bytes = await files.first.readAsBytes();
      // The backup is encrypted, but the picker's copy needn't linger.
      await PickerCache.purge();
      if (!mounted) return;
      setState(() {
        _file = bytes;
        _fileName = files.first.name;
        _phase = _Phase.unlock;
      });
    } on Object {
      setState(() => _error = "Couldn't read that file.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlock() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final contents = await ref
          .read(backupServiceProvider)
          .open(_file!, _password.text);
      if (!mounted) return;
      HapticFeedback.selectionClick();
      setState(() {
        _contents = contents;
        _phase = _Phase.review;
      });
    } on WrongBackupPassword {
      HapticFeedback.heavyImpact();
      setState(() => _error = 'That password doesn’t open this backup.');
    } on InvalidBackupFile catch (e) {
      setState(() => _error = e.reason);
    } on Object {
      setState(() => _error = 'Couldn’t open this backup.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final router = GoRouter.of(context);
    setState(() {
      _phase = _Phase.restoring;
      _error = null;
    });

    try {
      await ref
          .read(backupServiceProvider)
          .restore(
            _contents!,
            onProgress: (done, total) {
              if (mounted) setState(() => _progress = (done, total));
            },
          );
      // Everything on screen now reads from the restored vault.
      ref
        ..invalidate(linksControllerProvider)
        ..invalidate(passwordsControllerProvider)
        ..invalidate(memoriesControllerProvider)
        ..invalidate(memoryFoldersControllerProvider)
        ..invalidate(notesControllerProvider)
        ..invalidate(walletControllerProvider)
        ..invalidate(filesControllerProvider)
        ..invalidate(trashControllerProvider)
        ..invalidate(memoryThumbnailProvider);
      HapticFeedback.mediumImpact();
      router.go(AppRoutes.home);
      VaultIsland.show('Vault restored');
    } on Object {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.review;
        _error =
            'Restore failed, so nothing was changed. Your vault is just '
            'as it was.';
      });
    }
  }

  void _back() {
    switch (_phase) {
      case _Phase.pick || _Phase.restoring:
        context.pop();
      case _Phase.unlock:
        setState(() {
          _phase = _Phase.pick;
          _password.clear();
          _error = null;
        });
      case _Phase.review:
        setState(() {
          _phase = _Phase.unlock;
          _error = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _phase == _Phase.pick,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _phase != _Phase.restoring) _back();
      },
      child: switch (_phase) {
        _Phase.pick => _pickView(),
        _Phase.unlock => _unlockView(),
        _Phase.review => _reviewView(),
        _Phase.restoring => _restoringView(),
      },
    );
  }

  Widget _pickView() {
    return FlowScaffold(
      title: 'Restore',
      onClose: () => context.pop(),
      action: PrimaryButton(
        label: _busy ? 'Reading…' : 'Choose backup file',
        icon: Icons.folder_open_rounded,
        onPressed: _busy ? null : _pickFile,
      ),
      children: [
        const FlowHero(
          icon: Icons.settings_backup_restore_rounded,
          color: AppColors.ink,
          title: 'Restore from a backup',
          message:
              'Pick an Obsidian backup file, unlock it with its password, '
              'and review what’s inside before anything changes.',
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.xl),
          Callout(
            icon: Icons.error_outline_rounded,
            color: AppColors.danger,
            text: _error!,
          ),
        ],
      ],
    );
  }

  Widget _unlockView() {
    return FlowScaffold(
      title: 'Restore',
      onClose: _busy ? null : _back,
      action: PrimaryButton(
        label: _busy ? 'Unlocking…' : 'Unlock backup',
        icon: Icons.lock_open_rounded,
        onPressed: _busy || _password.text.isEmpty ? null : _unlock,
      ),
      children: [
        FlowHero(
          icon: Icons.lock_rounded,
          color: AppColors.ink,
          title: 'Enter backup password',
          message: _fileName ?? 'Backup file',
          busy: _busy,
        ),
        const SizedBox(height: AppSpacing.xl + 4),
        const FieldLabel('Backup password'),
        AppTextField(
          controller: _password,
          secret: true,
          obscured: _obscured,
          autofocus: true,
          hint: 'The password you chose when backing up',
          prefixIcon: Icons.key_rounded,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          errorText: _error,
          onSubmitted: (_) {
            if (!_busy && _password.text.isNotEmpty) _unlock();
          },
          suffix: IconButton(
            tooltip: _obscured ? 'Show password' : 'Hide password',
            onPressed: () => setState(() => _obscured = !_obscured),
            icon: Icon(
              _obscured
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _reviewView() {
    final c = _contents!;
    final current = (
      links: ref.read(linksControllerProvider).value?.length ?? 0,
      passwords: ref.read(passwordsControllerProvider).value?.length ?? 0,
      memories: ref.read(memoriesControllerProvider).value?.length ?? 0,
      notes: ref.read(notesControllerProvider).value?.length ?? 0,
      cards: ref.read(walletControllerProvider).value?.length ?? 0,
      files: ref.read(filesControllerProvider).value?.length ?? 0,
    );

    return FlowScaffold(
      title: 'Restore',
      onClose: _back,
      action: PrimaryButton(
        label: 'Replace my vault',
        icon: Icons.settings_backup_restore_rounded,
        onPressed: _restore,
      ),
      children: [
        FlowHero(
          icon: Icons.inventory_2_outlined,
          color: AppColors.success,
          title: 'Backup unlocked',
          message: 'Made ${RelativeDate.full(c.createdAt)}',
        ),
        const SizedBox(height: AppSpacing.xl),
        _Comparison(
          rows: [
            (
              icon: Icons.link_rounded,
              color: AppColors.ink,
              label: 'Links',
              backup: c.links.length,
              now: current.links,
            ),
            (
              icon: Icons.key_rounded,
              color: AppColors.ink,
              label: 'Passwords',
              backup: c.passwords.length,
              now: current.passwords,
            ),
            (
              icon: Icons.photo_library_rounded,
              color: AppColors.ink,
              label: 'Photos',
              backup: c.memories.length,
              now: current.memories,
            ),
            (
              icon: Icons.sticky_note_2_rounded,
              color: AppColors.ink,
              label: 'Notes',
              backup: c.notes.length,
              now: current.notes,
            ),
            (
              icon: Icons.wallet_rounded,
              color: AppColors.ink,
              label: 'Wallet',
              backup: c.cards.length,
              now: current.cards,
            ),
            (
              icon: Icons.folder_copy_rounded,
              color: AppColors.ink,
              label: 'Files',
              backup: c.files.length,
              now: current.files,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        Callout(
          icon: _error == null
              ? Icons.warning_amber_rounded
              : Icons.error_outline_rounded,
          color: AppColors.danger,
          text:
              _error ??
              'Restoring replaces everything in this vault with the backup. '
                  'Anything added since it was made will be gone.',
        ),
      ],
    );
  }

  Widget _restoringView() {
    final (done, total) = _progress;
    return FlowScaffold(
      title: 'Restore',
      onClose: null,
      children: [
        const SizedBox(height: AppSpacing.xxxl),
        FlowHero(
          icon: Icons.settings_backup_restore_rounded,
          color: AppColors.ink,
          title: 'Restoring your vault…',
          message: total == 0
              ? 'Almost there.'
              : 'Re-encrypting item $done of $total.',
          busy: true,
        ),
      ],
    );
  }
}

/// Backup vs current counts, side by side.
class _Comparison extends StatelessWidget {
  const _Comparison({required this.rows});

  final List<({IconData icon, Color color, String label, int backup, int now})>
  rows;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.labelMedium?.copyWith(color: AppColors.textMuted);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: AppColors.background,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Spacer(),
              SizedBox(
                width: 72,
                child: Text('Now', textAlign: TextAlign.end, style: muted),
              ),
              SizedBox(
                width: 72,
                child: Text('Backup', textAlign: TextAlign.end, style: muted),
              ),
            ],
          ),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Icon(r.icon, size: 20, color: r.color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      r.label,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    child: Text(
                      '${r.now}',
                      textAlign: TextAlign.end,
                      style: text.titleSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    child: Text(
                      '${r.backup}',
                      textAlign: TextAlign.end,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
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
