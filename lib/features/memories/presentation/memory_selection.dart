import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shell/application/nav_bar_visibility.dart';
import '../domain/memory_item.dart';
import 'memory_actions.dart';
import 'widgets/selection_bars.dart';

/// Multi-select for a photo grid: long-press starts it, taps then toggle,
/// Back or ✕ ends it. While selecting, the shell's nav steps aside for the
/// [SelectionActionBar].
mixin MemorySelection<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final Set<int> selectedIds = {};
  late final NavBarHidden _nav;
  bool _selecting = false;

  /// In selection mode (possibly with nothing picked yet).
  bool get selecting => _selecting;

  @override
  void initState() {
    super.initState();
    _nav = ref.read(navBarHiddenProvider.notifier);
  }

  @override
  void dispose() {
    // Providers can't change mid-teardown; hand the nav back right after.
    if (selecting) scheduleMicrotask(() => _nav.set(false));
    super.dispose();
  }

  void startSelection() {
    HapticFeedback.selectionClick();
    setState(() => _selecting = true);
    _nav.set(true);
  }

  void toggleSelected(MemoryItem item) {
    HapticFeedback.selectionClick();
    setState(() {
      _selecting = true;
      if (!selectedIds.remove(item.id)) selectedIds.add(item.id!);
    });
    _nav.set(true);
  }

  void selectAll(List<MemoryItem> items) {
    HapticFeedback.selectionClick();
    setState(() => selectedIds.addAll([for (final m in items) m.id!]));
  }

  void selectNone() => setState(selectedIds.clear);

  /// Leaves selection mode.
  void clearSelection() {
    setState(() {
      _selecting = false;
      selectedIds.clear();
    });
    _nav.set(false);
  }

  /// The picked photos still in [items] (some may have been deleted).
  List<MemoryItem> selectedIn(List<MemoryItem> items) =>
      items.where((m) => selectedIds.contains(m.id)).toList();

  /// Opens [item] normally, or toggles it while selecting.
  void tapPhoto(MemoryItem item, void Function(MemoryItem) open) =>
      selecting ? toggleSelected(item) : open(item);

  /// Wraps the screen so Back ends selection first, and floats the action
  /// bar over the bottom while selecting. [items] is what's on screen.
  Widget selectionFrame({
    required List<MemoryItem> items,
    required Widget child,
  }) {
    final picked = selectedIn(items);
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) clearSelection();
      },
      child: Stack(
        children: [
          child,
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SelectionActionBar(
              visible: selecting,
              enabled: picked.isNotEmpty,
              allFavorite:
                  picked.isNotEmpty && picked.every((m) => m.isFavorite),
              onMove: () async {
                if (await MemoryActions.moveMany(context, ref, picked)) {
                  clearSelection();
                }
              },
              onFavorite: () async {
                await MemoryActions.favoriteMany(context, ref, picked);
                clearSelection();
              },
              onSave: () async {
                await MemoryActions.saveToGallery(context, ref, picked);
                if (mounted) clearSelection();
              },
              onDelete: () async {
                if (await MemoryActions.deleteMany(context, ref, picked)) {
                  clearSelection();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Header shown in place of the screen's title while selecting.
  Widget selectionHeader(List<MemoryItem> items) {
    final picked = selectedIn(items).length;
    final allPicked = picked > 0 && picked == items.length;
    return SelectionHeader(
      count: picked,
      allSelected: allPicked,
      onClose: clearSelection,
      onToggleAll: () => allPicked ? selectNone() : selectAll(items),
    );
  }
}
