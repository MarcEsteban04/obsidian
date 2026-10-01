import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/aurora_background.dart';
import 'widgets/floating_nav_bar.dart';
import 'widgets/quick_add_button.dart';
import 'widgets/quick_add_sheet.dart';

/// Unlocked app frame: one shared aurora behind every tab, with the
/// floating nav bar and quick-add button hovering over the content.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  bool _quickAddOpen = false;

  void _onTab(int index) {
    // Re-tapping the current tab returns it to its root.
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  Future<void> _openQuickAdd() async {
    setState(() => _quickAddOpen = true);
    await QuickAddSheet.show(context);
    if (mounted) setState(() => _quickAddOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // Keep the floating nav pinned to the bottom; the keyboard covers it.
      resizeToAvoidBottomInset: false,
      body: AuroraBackground(
        child: Stack(
          children: [
            widget.navigationShell,
            Positioned(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: 0,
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
          ],
        ),
      ),
    );
  }
}
