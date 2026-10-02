import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/routes.dart';
import '../../../core/security/lock_suspension.dart';
import '../../../core/storage/picker_cache.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/vault_island.dart';
import '../../memories/presentation/widgets/add_memory_sheet.dart';
import '../application/capsules_controller.dart';
import '../domain/capsule_time.dart';

/// Write a capsule, add photos, pick the day it opens, and seal it.
class CapsuleEditorScreen extends ConsumerStatefulWidget {
  const CapsuleEditorScreen({super.key});

  @override
  ConsumerState<CapsuleEditorScreen> createState() =>
      _CapsuleEditorScreenState();
}

class _CapsuleEditorScreenState extends ConsumerState<CapsuleEditorScreen> {
  final _title = TextEditingController();
  final _message = TextEditingController();
  final _photos = <XFile>[];
  final _picker = ImagePicker();
  late DateTime _opensOn = _inMonths(12);

  /// Which preset is chosen, or null for a picked date.
  int? _preset = 12;
  bool _sealing = false;

  static const _presets = [
    (1, '1 month'),
    (6, '6 months'),
    (12, '1 year'),
    (60, '5 years'),
  ];
  static const _maxPhotos = 20;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _message]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    // Unsealed picks are plain copies in the cache: wipe them.
    if (!_sealing) {
      for (final file in _photos) {
        File(file.path).delete().ignore();
      }
      PickerCache.purge();
    }
    super.dispose();
  }

  /// The start of the day [months] from today.
  static DateTime _inMonths(int months) {
    final now = DateTime.now();
    return DateTime(now.year, now.month + months, now.day);
  }

  bool get _hasContent => _message.text.trim().isNotEmpty || _photos.isNotEmpty;
  bool get _valid => _title.text.trim().isNotEmpty && _hasContent;

  Future<void> _addPhotos() async {
    final source = await AddMemorySheet.show(context);
    if (source == null) return;
    final List<XFile> picked;
    try {
      picked = await LockSuspension.during(
        () async => switch (source) {
          MemorySource.gallery => await _picker.pickMultiImage(
            maxWidth: 3840,
            maxHeight: 3840,
            imageQuality: 92,
          ),
          MemorySource.camera => [
            ?await _picker.pickImage(
              source: ImageSource.camera,
              maxWidth: 3840,
              maxHeight: 3840,
              imageQuality: 92,
            ),
          ],
        },
      );
    } on PlatformException {
      VaultIsland.show("Couldn't open the photo picker");
      return;
    }
    if (!mounted || picked.isEmpty) return;
    final room = _maxPhotos - _photos.length;
    setState(() => _photos.addAll(picked.take(room)));
    if (picked.length > room) {
      VaultIsland.show('A capsule holds up to $_maxPhotos photos');
    }
  }

  void _removePhoto(XFile file) {
    HapticFeedback.selectionClick();
    setState(() => _photos.remove(file));
    File(file.path).delete().ignore();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: _opensOn.isBefore(tomorrow) ? tomorrow : _opensOn,
      firstDate: tomorrow,
      lastDate: DateTime(now.year + 100),
      helpText: 'Opens on',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme
              .copyWith(primary: AppColors.ink, onPrimary: AppColors.onInk),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _opensOn = picked;
      _preset = null;
    });
  }

  Future<void> _seal() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final until = CapsuleTime.until(_opensOn.difference(DateTime.now()));
    final confirmed = await ConfirmSheet.show(
      context,
      title: 'Seal it until ${RelativeDate.long(_opensOn)}?',
      message: "Nobody can open it before then, not even you. It opens $until.",
      icon: Icons.lock_clock_outlined,
      confirmLabel: 'Seal capsule',
      destructive: false,
    );
    if (!confirmed || !mounted) return;

    setState(() => _sealing = true);
    final router = GoRouter.of(context);
    final capsule = await ref
        .read(capsulesControllerProvider.notifier)
        .seal(
          title: _title.text,
          message: _message.text,
          unlockAt: _opensOn,
          photos: _photos,
        );
    HapticFeedback.heavyImpact();
    router
      ..go(AppRoutes.capsules)
      ..push(AppRoutes.capsuleView(capsule.id!));
    VaultIsland.show('Capsule sealed · opens $until');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final until = CapsuleTime.until(_opensOn.difference(DateTime.now()));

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
                        'New time capsule',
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
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: [
                    _OpensOnCard(date: _opensOn, until: until),
                    const SizedBox(height: AppSpacing.md),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final (months, label) in _presets)
                            FilterPill(
                              label: label,
                              active: _preset == months,
                              onTap: () => setState(() {
                                _preset = months;
                                _opensOn = _inMonths(months);
                              }),
                            ),
                          FilterPill(
                            label: _preset == null
                                ? RelativeDate.full(_opensOn)
                                : 'Pick a date',
                            icon: Icons.calendar_month_outlined,
                            active: _preset == null,
                            onTap: _pickDate,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const FieldLabel('Name'),
                    AppTextField(
                      controller: _title,
                      autofocus: true,
                      hint: 'e.g. Letter to me at 30',
                      prefixIcon: Icons.hourglass_top_rounded,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Message'),
                    AppTextField(
                      controller: _message,
                      hint:
                          'Write to your future self: what matters now, '
                          'what you hope for, what you want to remember…',
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      minLines: 6,
                      maxLines: 14,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    FieldLabel('Photos', optional: _message.text.isNotEmpty),
                    _PhotoRow(
                      photos: _photos,
                      canAdd: _photos.length < _maxPhotos,
                      onAdd: _addPhotos,
                      onRemove: _removePhoto,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'Once sealed it can\'t be read or changed until '
                            'that day. When it opens, its photos join Photos.',
                            style: text.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                child: PrimaryButton(
                  label: _sealing ? 'Sealing…' : 'Seal capsule',
                  icon: Icons.lock_rounded,
                  onPressed: _valid && !_sealing ? _seal : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The chosen day, big: "Opens Saturday, Oct 3, 2027 · in 1 year".
class _OpensOnCard extends StatelessWidget {
  const _OpensOnCard({required this.date, required this.until});

  final DateTime date;
  final String until;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: AppColors.inkGradient,
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: AppColors.onInk,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  RelativeDate.full(date).split(' ').first.toUpperCase(),
                  style: text.labelSmall?.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                Text(
                  '${date.day}',
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Opens ${RelativeDate.long(date)}',
                  style: text.titleSmall?.copyWith(
                    color: AppColors.onInk,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  until,
                  style: text.bodySmall?.copyWith(color: AppColors.onInkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoRow extends StatelessWidget {
  const _PhotoRow({
    required this.photos,
    required this.canAdd,
    required this.onAdd,
    required this.onRemove,
  });

  final List<XFile> photos;
  final bool canAdd;
  final VoidCallback onAdd;
  final ValueChanged<XFile> onRemove;

  static const _size = 84.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _size,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (canAdd)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Pressable(
                onTap: onAdd,
                child: Container(
                  width: _size,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          for (final file in photos)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.file(
                      File(file.path),
                      width: _size,
                      height: _size,
                      fit: BoxFit.cover,
                      cacheWidth: 240,
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () => onRemove(file),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.ink,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: AppColors.onInk,
                        ),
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
