import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/platform/external_file.dart';
import '../../../core/storage/picker_cache.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_background.dart';
import '../../files/presentation/file_actions.dart';
import '../../import/presentation/import_actions.dart';
import '../../memories/presentation/memory_actions.dart';
import '../../trash/application/trash_controller.dart';
import '../application/nav_bar_visibility.dart';
import 'widgets/floating_nav_bar.dart';
import 'widgets/quick_add_button.dart';
import 'widgets/quick_add_sheet.dart';

/// Unlocked app frame: one shared aurora behind every tab, with the
/// floating nav bar and quick-add button hovering over the content.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _quickAddOpen = false;

  @override
  void initState() {
    super.initState();
    // Each time the vault opens, erase what has sat in Recently deleted
    // for more than 30 days.
    ref.read(trashControllerProvider.notifier).purgeExpired().ignore();
    // Plain copies handed to other apps or left by a picker are wiped.
    ExternalFile.purge().ignore();
    PickerCache.purge().ignore();
  }

  @override
  void dispose() {
    // The vault is locking: no plain copy of a file outlives it.
    ExternalFile.purge().ignore();
    super.dispose();
  }

  void _onTab(int index) {
    // Re-tapping the current tab returns it to its root.
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  Future<void> _openQuickAdd() async {
    setState(() => _quickAddOpen = true);
    final action = await QuickAddSheet.show(context);
    if (!mounted) return;
    setState(() => _quickAddOpen = false);

    switch (action) {
      case QuickAddAction.link:
        context.push(AppRoutes.linkNew);
      case QuickAddAction.password:
        context.push(AppRoutes.passwordNew);
      case QuickAddAction.note:
        context.push(AppRoutes.noteNew);
      case QuickAddAction.card:
        context.push(AppRoutes.cardNew);
      case QuickAddAction.file:
        await FileActions.add(context, ref, goToList: true);
      case QuickAddAction.import:
        await ImportActions.pick(context);
      case QuickAddAction.memory:
        await MemoryActions.add(context, ref, goToTab: true);
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final navHidden = ref.watch(navBarHiddenProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      // Keep the floating nav pinned to the bottom; the keyboard covers it.
      resizeToAvoidBottomInset: false,
      body: AppBackground(
        child: Stack(
          children: [
            widget.navigationShell,
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: 0,
              child: IgnorePointer(
                ignoring: navHidden,
                child: AnimatedSlide(
                  offset: navHidden ? const Offset(0, 1.6) : Offset.zero,
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Row(
                      children: [
                        Expanded(
                          child: FloatingNavBar(
                            currentIndex: widget.navigationShell.currentIndex,
                            onSelected: _onTab,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        QuickAddButton(
                          open: _quickAddOpen,
                          onPressed: _openQuickAdd,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
