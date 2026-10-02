import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/security/lock_suspension.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/strength_meter.dart';
import '../application/last_backup.dart';
import '../data/backup_service.dart';
import '../../../core/widgets/callout.dart';
import '../../../core/widgets/flow_scaffold.dart';

enum _Phase { form, working, done }

/// Creates a password-encrypted backup of the whole vault and lets the
/// user save it wherever they like.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  static const _minLength = 8;

  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscured = true;
  _Phase _phase = _Phase.form;
  String? _error;
  int _savedBytes = 0;

  @override
  void initState() {
    super.initState();
    for (final c in [_password, _confirm]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _valid =>
      _password.text.length >= _minLength && _password.text == _confirm.text;

  String? get _confirmError {
    if (_confirm.text.isEmpty || _password.text.startsWith(_confirm.text)) {
      return null;
    }
    return _confirm.text == _password.text ? null : "Passwords don't match";
  }

  static String _fileName() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'obsidian-backup-${now.year}-${two(now.month)}-${two(now.day)}'
        '.obsidian';
  }

  static String _size(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _create() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _phase = _Phase.working;
      _error = null;
    });

    try {
      final bytes = await ref
          .read(backupServiceProvider)
          .create(_password.text);
      final saved = await LockSuspension.during(
        () => FilePicker.saveFile(
          fileName: _fileName(),
          bytes: bytes,
          dialogTitle: 'Save your Obsidian backup',
        ),
      );
      if (!mounted) return;

      if (saved == null) {
        // Cancelled in the save dialog; let them try again.
        setState(() => _phase = _Phase.form);
        return;
      }
      await ref.read(lastBackupProvider.notifier).markNow();
      HapticFeedback.mediumImpact();
      setState(() {
        _savedBytes = bytes.length;
        _phase = _Phase.done;
      });
    } on Object catch (error, stack) {
      debugPrint('Backup failed: $error\n$stack');
      if (!mounted) return;
      setState(() {
        _phase = _Phase.form;
        _error = "Couldn't create the backup. Please try again.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.form => _form(context),
      _Phase.working => FlowScaffold(
        title: 'Back up vault',
        onClose: null,
        children: const [
          SizedBox(height: AppSpacing.xxxl),
          FlowHero(
            icon: Icons.lock_rounded,
            color: AppColors.ink,
            title: 'Sealing your vault…',
            message:
                'Encrypting every link, password and photo with your '
                'backup password.',
            busy: true,
          ),
        ],
      ),
      _Phase.done => FlowScaffold(
        title: 'Back up vault',
        onClose: () => context.pop(),
        action: PrimaryButton(
          label: 'Done',
          icon: Icons.check_rounded,
          onPressed: () => context.pop(),
        ),
        children: [
          const SizedBox(height: AppSpacing.xxxl),
          FlowHero(
            icon: Icons.verified_rounded,
            color: AppColors.success,
            title: 'Backup saved',
            message:
                '${_fileName()} · ${_size(_savedBytes)}\n'
                'Keep it somewhere safe, like a cloud drive or USB stick.',
          ),
          const SizedBox(height: AppSpacing.xl),
          const Callout(
            icon: Icons.key_rounded,
            color: AppColors.ink,
            text:
                'You’ll need your backup password to restore it. It isn’t '
                'stored anywhere, so write it down if you might forget it.',
          ),
        ],
      ),
    };
  }

  Widget _form(BuildContext context) {
    return FlowScaffold(
      title: 'Back up vault',
      onClose: () => context.pop(),
      action: PrimaryButton(
        label: 'Create backup',
        icon: Icons.download_rounded,
        onPressed: _valid ? _create : null,
      ),
      children: [
        const FlowHero(
          icon: Icons.cloud_download_outlined,
          color: AppColors.ink,
          title: 'One file, fully encrypted',
          message:
              'Your whole vault, photos, cards and files included, sealed '
              'with a password you choose. Restore it on this phone or a '
              'new one.',
        ),
        const SizedBox(height: AppSpacing.xl + 4),
        const FieldLabel('Backup password'),
        AppTextField(
          controller: _password,
          secret: true,
          obscured: _obscured,
          autofocus: true,
          hint: 'At least $_minLength characters',
          prefixIcon: Icons.key_rounded,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.next,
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
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _password.text.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                  child: StrengthMeter(password: _password.text),
                ),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        const FieldLabel('Confirm password'),
        AppTextField(
          controller: _confirm,
          secret: true,
          obscured: _obscured,
          hint: 'Type it again',
          prefixIcon: Icons.key_rounded,
          keyboardType: TextInputType.visiblePassword,
          textInputAction: TextInputAction.done,
          errorText: _confirmError,
          onSubmitted: (_) {
            if (_valid) _create();
          },
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        Callout(
          icon: _error == null
              ? Icons.warning_amber_rounded
              : Icons.error_outline_rounded,
          color: _error == null ? AppColors.ink : AppColors.danger,
          text:
              _error ??
              'If you forget this password, the backup can’t be opened. '
                  'Not by you, and not by anyone else.',
        ),
      ],
    );
  }
}
