import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/pressable.dart';
import '../../application/memories_controller.dart';
import '../../application/memory_folders_controller.dart';

/// What the user picked in [MoveToFolderSheet].
sealed class FolderChoice {
  const FolderChoice();
}

/// Move into an existing folder, or to unsorted when [folderId] is null.
class ExistingFolder extends FolderChoice {
  const ExistingFolder(this.folderId);

  final int? folderId;
}

/// Create a new folder and move there.
class NewFolder extends FolderChoice {
  const NewFolder();
}

/// Lists folders to move a photo into, marking where it is now.
class MoveToFolderSheet extends ConsumerWidget {
  const MoveToFolderSheet({
    super.key,
    required this.currentFolderId,
    this.count = 1,
  });

  /// Where the photos are now, marked in the list. Pass [mixed] when they
  /// come from different places, so nothing is marked.
  final int? currentFolderId;
  final int count;

  static const mixed = -1;

  static Future<FolderChoice?> show(
    BuildContext context, {
    required int? currentFolderId,
    int count = 1,
  }) {
    return showAppSheet<FolderChoice>(
      context,
      builder: (_) =>
          MoveToFolderSheet(currentFolderId: currentFolderId, count: count),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final folders = ref.watch(memoryFoldersControllerProvider).value ?? [];
    final memories = ref.watch(memoriesControllerProvider).value ?? [];
    int countIn(int? id) => memories.where((m) => m.folderId == id).length;

    return AppSheet(
      children: [
        Text(
          count == 1 ? 'Move to folder' : 'Move $count photos',
          style: text.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Each photo lives in one folder.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg + 4),
        ConstrainedBox(
          // Long folder lists scroll inside the sheet.
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.45,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              _Row(
                icon: Icons.add_rounded,
                title: 'New folder',
                subtitle: count == 1
                    ? 'Create one and move this photo there'
                    : 'Create one and move them there',
                inverted: true,
                onTap: () => Navigator.pop(context, const NewFolder()),
              ),
              for (final folder in folders)
                _Row(
                  icon: Icons.folder_rounded,
                  title: folder.name,
                  subtitle: _count(countIn(folder.id)),
                  selected: folder.id == currentFolderId,
                  onTap: () =>
                      Navigator.pop(context, ExistingFolder(folder.id)),
                ),
              _Row(
                icon: Icons.inbox_outlined,
                title: 'No folder',
                subtitle: count == 1
                    ? 'Keep it with your unsorted photos'
                    : 'Keep them with your unsorted photos',
                selected: currentFolderId == null,
                onTap: () => Navigator.pop(context, const ExistingFolder(null)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _count(int n) => '$n ${n == 1 ? 'photo' : 'photos'}';
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.selected = false,
    this.inverted = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool selected;

  /// Ink icon tile, for the "New folder" action.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: AppColors.background,
            border: Border.all(
              color: selected ? AppColors.ink : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: inverted ? AppColors.ink : AppColors.surface,
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: inverted ? AppColors.onInk : AppColors.ink,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: AppColors.ink,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
