import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/favorite_button.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/pressable.dart';
import '../application/memories_controller.dart';
import '../application/memory_images.dart';
import '../domain/memory_item.dart';
import 'memory_actions.dart';
import 'widgets/memory_thumbnail.dart';

/// Full-screen photo viewer: swipe between memories, pinch or double-tap
/// to zoom, tap to hide the controls.
class MemoryViewerScreen extends ConsumerStatefulWidget {
  const MemoryViewerScreen({
    super.key,
    required this.initialId,
    this.favoritesOnly = false,
    this.folderId,
  });

  final int initialId;

  /// Page only through favorites (when opened from that filter).
  final bool favoritesOnly;

  /// Page only through this folder (when opened from a folder).
  final int? folderId;

  @override
  ConsumerState<MemoryViewerScreen> createState() => _MemoryViewerScreenState();
}

class _MemoryViewerScreenState extends ConsumerState<MemoryViewerScreen> {
  late final PageController _pages;
  late int _currentId = widget.initialId;
  bool _chrome = true;
  bool _zoomed = false;

  /// The photos to page through. The current one always stays, so
  /// un-starring or moving it doesn't yank it out from under you.
  List<MemoryItem> _items(List<MemoryItem> all) {
    final folderId = widget.folderId;
    if (!widget.favoritesOnly && folderId == null) return all;
    return all
        .where(
          (m) =>
              m.id == _currentId ||
              ((!widget.favoritesOnly || m.isFavorite) &&
                  (folderId == null || m.folderId == folderId)),
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    final all = ref.read(memoriesControllerProvider).value ?? const [];
    final index = _items(all).indexWhere((m) => m.id == widget.initialId);
    _pages = PageController(initialPage: index < 0 ? 0 : index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _delete(MemoryItem item) async {
    if (await MemoryActions.delete(context, ref, item) && mounted) {
      context.pop();
    }
  }

  static String _size(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(memoriesControllerProvider).value ?? const [];
    final items = _items(all);
    final index = items.indexWhere((m) => m.id == _currentId);
    if (index < 0) return const ColoredBox(color: Colors.black);
    final item = items[index];
    final text = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pages,
              physics: _zoomed
                  ? const NeverScrollableScrollPhysics()
                  : const BouncingScrollPhysics(),
              itemCount: items.length,
              onPageChanged: (i) => setState(() {
                _currentId = items[i].id!;
                _zoomed = false;
              }),
              itemBuilder: (context, i) => _ZoomablePhoto(
                key: ValueKey(items[i].id),
                item: items[i],
                onTap: () => setState(() => _chrome = !_chrome),
                onZoomChanged: (zoomed) {
                  if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
                },
              ),
            ),
            _Chrome(
              visible: _chrome,
              alignment: Alignment.topCenter,
              child: Row(
                children: [
                  CircleIconButton(
                    onDark: true,
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          RelativeDate.full(item.createdAt),
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.onInk,
                          ),
                        ),
                        Text(
                          '${index + 1} of ${items.length} · '
                          '${_size(item.sizeBytes)}',
                          style: text.labelMedium?.copyWith(
                            color: AppColors.onInkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _GlassCircle(
                    child: IconButton(
                      tooltip: 'Save to phone',
                      onPressed: () =>
                          MemoryActions.saveToGallery(context, ref, [item]),
                      icon: const Icon(
                        Icons.download_rounded,
                        color: AppColors.onInk,
                        size: 23,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _GlassCircle(
                    child: FavoriteButton(
                      size: 24,
                      activeColor: AppColors.onInk,
                      isFavorite: item.isFavorite,
                      onPressed: () => ref
                          .read(memoriesControllerProvider.notifier)
                          .toggleFavorite(item),
                    ),
                  ),
                ],
              ),
            ),
            _Chrome(
              visible: _chrome,
              alignment: Alignment.bottomCenter,
              child: _CaptionBar(
                caption: item.caption,
                inFolder: item.folderId != null,
                onEdit: () => MemoryActions.editCaption(context, ref, item),
                onMove: () => MemoryActions.moveToFolder(context, ref, item),
                onDelete: () => _delete(item),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One photo with pinch and double-tap zoom. The thumbnail shows at once;
/// the full image fades in over it once decrypted.
class _ZoomablePhoto extends ConsumerStatefulWidget {
  const _ZoomablePhoto({
    super.key,
    required this.item,
    required this.onTap,
    required this.onZoomChanged,
  });

  final MemoryItem item;
  final VoidCallback onTap;
  final ValueChanged<bool> onZoomChanged;

  @override
  ConsumerState<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends ConsumerState<_ZoomablePhoto>
    with SingleTickerProviderStateMixin {
  final _transform = TransformationController();
  late final _zoomAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addListener(_applyZoomAnimation);
  Animation<Matrix4>? _zoomTween;
  Offset _doubleTapAt = Offset.zero;

  static const _doubleTapScale = 2.6;

  @override
  void dispose() {
    _zoomAnimation.dispose();
    _transform.dispose();
    super.dispose();
  }

  bool get _isZoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  void _applyZoomAnimation() {
    _transform.value = _zoomTween!.value;
  }

  void _toggleZoom() {
    HapticFeedback.selectionClick();
    final target = _isZoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -_doubleTapAt.dx * (_doubleTapScale - 1),
              -_doubleTapAt.dy * (_doubleTapScale - 1),
              0,
              1,
            )
            ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1));
    _zoomTween = Matrix4Tween(begin: _transform.value, end: target).animate(
      CurvedAnimation(parent: _zoomAnimation, curve: Curves.easeOutCubic),
    );
    _zoomAnimation.forward(from: 0);
    widget.onZoomChanged(!_isZoomed);
  }

  @override
  Widget build(BuildContext context) {
    final full = ref.watch(memoryFullImageProvider(widget.item.fileId)).value;

    return GestureDetector(
      onTap: widget.onTap,
      onDoubleTapDown: (details) => _doubleTapAt = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        maxScale: 5,
        onInteractionEnd: (_) => widget.onZoomChanged(_isZoomed),
        child: Center(
          child: AspectRatio(
            aspectRatio: widget.item.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MemoryThumbnail(
                  fileId: widget.item.fileId,
                  fit: BoxFit.contain,
                ),
                if (full != null)
                  Image.memory(
                    full,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    frameBuilder: (context, child, frame, wasSync) {
                      if (wasSync) return child;
                      return AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: const Duration(milliseconds: 220),
                        child: child,
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Top or bottom control strip that slides and fades away on tap.
class _Chrome extends StatelessWidget {
  const _Chrome({
    required this.visible,
    required this.alignment,
    required this.child,
  });

  final bool visible;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final top = alignment == Alignment.topCenter;
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : Offset(0, top ? -0.3 : 0.3),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: top ? Alignment.topCenter : Alignment.bottomCenter,
                  end: top ? Alignment.bottomCenter : Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.65),
                    Colors.black.withValues(alpha: 0),
                  ],
                ),
              ),
              child: SafeArea(
                top: top,
                bottom: !top,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    top ? AppSpacing.sm : AppSpacing.xl,
                    AppSpacing.lg,
                    top ? AppSpacing.xl : AppSpacing.lg,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CaptionBar extends StatelessWidget {
  const _CaptionBar({
    required this.caption,
    required this.inFolder,
    required this.onEdit,
    required this.onMove,
    required this.onDelete,
  });

  final String caption;
  final bool inFolder;
  final VoidCallback onEdit;
  final VoidCallback onMove;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final empty = caption.isEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 10,
      children: [
        Expanded(
          child: Pressable(
            onTap: onEdit,
            child: _Frosted(
              radius: 20,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        empty ? 'Add a caption…' : caption,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          color: empty ? AppColors.onInkMuted : AppColors.onInk,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.onInkMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        CircleIconButton(
          onDark: true,
          icon: inFolder
              ? Icons.drive_file_move_rounded
              : Icons.drive_file_move_outlined,
          tooltip: 'Move to folder',
          size: 52,
          onPressed: onMove,
        ),
        CircleIconButton(
          onDark: true,
          icon: Icons.delete_outline_rounded,
          tooltip: 'Delete memory',
          size: 52,
          onPressed: onDelete,
        ),
      ],
    );
  }
}

class _GlassCircle extends StatelessWidget {
  const _GlassCircle({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _Frosted(
      radius: 100,
      child: SizedBox.square(dimension: 46, child: Center(child: child)),
    );
  }
}

class _Frosted extends StatelessWidget {
  const _Frosted({required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: shape,
            color: Colors.white.withValues(alpha: 0.08),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: child,
        ),
      ),
    );
  }
}
