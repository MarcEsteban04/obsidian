import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../files/application/files_controller.dart';
import '../../../links/application/links_controller.dart';
import '../../../links/presentation/widgets/link_details_sheet.dart';
import '../../../memories/application/memories_controller.dart';
import '../../../memories/application/memory_folders_controller.dart';
import '../../../notes/application/notes_controller.dart';
import '../../../passwords/application/passwords_controller.dart';
import '../../../passwords/presentation/widgets/password_details_sheet.dart';
import '../../../wallet/application/wallet_controller.dart';
import '../../application/vault_context.dart';

/// An item Obsidia mentioned, shown inline as a chip that opens it.
class VaultRefChip extends ConsumerWidget {
  const VaultRefChip({super.key, required this.kind, required this.id});

  final VaultRefKind kind;
  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resolved = _resolve(context, ref);
    final text = Theme.of(context).textTheme;
    final missing = resolved == null;

    return Pressable(
      onTap: resolved?.open,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 1),
        padding: const EdgeInsets.fromLTRB(7, 3, 9, 3),
        constraints: const BoxConstraints(maxWidth: 230),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(100),
          color: missing ? AppColors.surface : AppColors.background,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            Icon(
              _icon,
              size: 14,
              color: missing ? AppColors.textMuted : AppColors.ink,
            ),
            Flexible(
              child: Text(
                resolved?.label ?? 'Removed item',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: missing ? AppColors.textMuted : AppColors.ink,
                  decoration: missing ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData get _icon => switch (kind) {
    VaultRefKind.link => Icons.link_rounded,
    VaultRefKind.login => Icons.key_rounded,
    VaultRefKind.note => Icons.sticky_note_2_outlined,
    VaultRefKind.card => Icons.wallet_rounded,
    VaultRefKind.file => Icons.insert_drive_file_outlined,
    VaultRefKind.folder => Icons.folder_rounded,
    VaultRefKind.photo => Icons.photo_outlined,
  };

  ({String label, VoidCallback open})? _resolve(
    BuildContext context,
    WidgetRef ref,
  ) {
    T? find<T>(List<T>? items, int? Function(T) idOf) =>
        items?.where((item) => idOf(item) == id).firstOrNull;

    switch (kind) {
      case VaultRefKind.link:
        final link = find(
          ref.watch(linksControllerProvider).value,
          (l) => l.id,
        );
        if (link == null) return null;
        return (
          label: link.title,
          open: () => LinkDetailsSheet.show(context, link),
        );
      case VaultRefKind.login:
        final login = find(
          ref.watch(passwordsControllerProvider).value,
          (p) => p.id,
        );
        if (login == null) return null;
        return (
          label: login.title,
          open: () => PasswordDetailsSheet.show(context, login),
        );
      case VaultRefKind.note:
        final note = find(
          ref.watch(notesControllerProvider).value,
          (n) => n.id,
        );
        if (note == null) return null;
        return (
          label: note.title,
          open: () => context.push(AppRoutes.noteView(id)),
        );
      case VaultRefKind.card:
        final card = find(
          ref.watch(walletControllerProvider).value,
          (c) => c.id,
        );
        if (card == null) return null;
        return (
          label: card.title,
          open: () => context.push(AppRoutes.cardView(id)),
        );
      case VaultRefKind.file:
        final file = find(
          ref.watch(filesControllerProvider).value,
          (f) => f.id,
        );
        if (file == null) return null;
        return (
          label: file.name,
          open: () => context.push(AppRoutes.fileView(id)),
        );
      case VaultRefKind.folder:
        final folder = find(
          ref.watch(memoryFoldersControllerProvider).value,
          (f) => f.id,
        );
        if (folder == null) return null;
        return (
          label: folder.name,
          // Folders live in the Photos tab; the chat picks up where it was.
          open: () => context.go(AppRoutes.memoryFolder(id)),
        );
      case VaultRefKind.photo:
        final photo = find(
          ref.watch(memoriesControllerProvider).value,
          (m) => m.id,
        );
        if (photo == null) return null;
        return (
          label: photo.caption.isEmpty ? 'Photo' : photo.caption,
          open: () => context.push(AppRoutes.memoryView(id)),
        );
    }
  }
}
