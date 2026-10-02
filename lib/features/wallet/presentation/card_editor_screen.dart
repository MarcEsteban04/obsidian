import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/routes.dart';
import '../../../core/security/lock_suspension.dart';
import '../../../core/storage/encrypted_media_store.dart';
import '../../../core/storage/picker_cache.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sheet_option_tile.dart';
import '../../../core/widgets/vault_island.dart';
import '../../assistant/data/ai_client.dart';
import '../../assistant/presentation/widgets/chat_message_view.dart';
import '../application/card_reader.dart';
import '../application/wallet_controller.dart';
import '../domain/card_photo.dart';
import '../domain/wallet_card.dart';
import 'widgets/card_kind_icon.dart';
import 'widgets/card_photo_slot.dart';

/// Add a card, or edit one when [cardId] is given: photos of both sides,
/// then the details, which Obsidia can read off the photos.
class CardEditorScreen extends ConsumerStatefulWidget {
  const CardEditorScreen({super.key, this.cardId});

  final int? cardId;

  @override
  ConsumerState<CardEditorScreen> createState() => _CardEditorScreenState();
}

class _CardEditorScreenState extends ConsumerState<CardEditorScreen> {
  late final WalletCard? _existing = widget.cardId == null
      ? null
      : ref.read(walletControllerProvider.notifier).byId(widget.cardId!);

  late CardKind _kind = _existing?.kind ?? CardKind.id;
  late final _title = TextEditingController(text: _existing?.title);
  late final _number = TextEditingController(text: _existing?.number);
  late final _holder = TextEditingController(text: _existing?.holder);
  late final _details = TextEditingController(text: _existing?.details);
  late DateTime? _expiresOn = _existing?.expiresOn;
  late CardPhoto? _front = _saved(_existing?.frontFileId);
  late CardPhoto? _back = _saved(_existing?.backFileId);
  late bool _favorite = _existing?.isFavorite ?? false;
  bool _reading = false;
  bool _scanned = false;
  bool _saving = false;

  /// Fields Obsidia filled that the user hasn't touched since; a later
  /// scan may replace these, but never anything the user typed or chose.
  final _aiFilled = <_Field>{};
  late bool _kindChosen = _isEdit;

  /// Bumped to cancel a scan in flight (photo removed, or Stop tapped).
  int _scanId = 0;

  static final _picker = ImagePicker();

  bool get _isEdit => _existing != null;
  bool get _valid =>
      _title.text.trim().isNotEmpty ||
      _number.text.trim().isNotEmpty ||
      _front != null ||
      _back != null;

  static CardPhoto? _saved(String? fileId) =>
      fileId == null ? null : SavedCardPhoto(fileId);

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _number, _holder, _details]) {
      c.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _number, _holder, _details]) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  /// Asks for a photo of one side; null if the user backed out.
  Future<Uint8List?> _takePhoto({required bool back, bool offerSkip = false}) async {
    final source = await showAppSheet<ImageSource>(
      context,
      builder: (_) => _PhotoSourceSheet(
        side: back ? 'back' : 'front',
        offerSkip: offerSkip,
      ),
    );
    if (source == null) return null;

    final XFile? file;
    try {
      file = await LockSuspension.during(
        () => _picker.pickImage(
          source: source,
          maxWidth: 2400,
          maxHeight: 2400,
          imageQuality: 90,
        ),
      );
    } on PlatformException {
      VaultIsland.show("Couldn't open the camera or photos");
      return null;
    }
    if (file == null) return null;

    // Kept in memory only; it's encrypted into the vault on save.
    final bytes = await file.readAsBytes();
    try {
      await File(file.path).delete();
    } on FileSystemException {
      // Already gone.
    }
    await PickerCache.purge();
    return bytes;
  }

  /// Adds or replaces one side. A new front goes straight on to the back
  /// (if there isn't one yet), then Obsidia reads both and fills the form.
  Future<void> _pick({required bool back}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final bytes = await _takePhoto(back: back);
    if (bytes == null || !mounted) return;
    _cancelScan();
    setState(() {
      if (back) {
        _back = PickedCardPhoto(bytes);
      } else {
        _front = PickedCardPhoto(bytes);
      }
    });

    if (!back && _back == null) {
      final backBytes = await _takePhoto(back: true, offerSkip: true);
      if (!mounted) return;
      if (backBytes != null) setState(() => _back = PickedCardPhoto(backBytes));
    }
    if (CardReader.available) await _scan(auto: true);
  }

  void _removePhoto({required bool back}) {
    _cancelScan();
    setState(() {
      if (back) {
        _back = null;
      } else {
        _front = null;
      }
    });
  }

  void _cancelScan() {
    _scanId++;
    if (_reading) setState(() => _reading = false);
  }

  /// The user typed in [field], so a later scan leaves it alone.
  void _touched(_Field field) => _aiFilled.remove(field);

  Future<Uint8List> _bytesOf(CardPhoto photo) async => switch (photo) {
    PickedCardPhoto(:final bytes) => bytes,
    SavedCardPhoto(:final fileId) => await ref
        .read(mediaStoreProvider)
        .readFull(fileId),
  };

  /// Has Obsidia read the photos and fill in the form: empty fields, and
  /// ones it filled before, but never what the user typed or chose.
  Future<void> _scan({bool auto = false}) async {
    final sides = [?_front, ?_back];
    if (sides.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final id = ++_scanId;
    setState(() => _reading = true);

    try {
      final photos = [for (final side in sides) await _bytesOf(side)];
      final scan = await ref.read(cardReaderProvider).read(photos);
      // The photos changed or the user stopped it meanwhile.
      if (!mounted || id != _scanId) return;
      _scanned = true;
      if (scan.isEmpty && scan.kind == null) {
        VaultIsland.show(
          "Obsidia couldn't read this card · fill it in yourself",
          tone: IslandTone.info,
        );
        return;
      }

      var filled = 0;
      void fill(_Field field, TextEditingController controller, String value) {
        if (value.isEmpty) return;
        final free =
            controller.text.trim().isEmpty || _aiFilled.contains(field);
        if (!free || controller.text == value) return;
        controller.text = value;
        _aiFilled.add(field);
        filled++;
      }

      setState(() {
        if (scan.kind case final kind? when !_kindChosen) _kind = kind;
        fill(_Field.title, _title, scan.title);
        fill(_Field.number, _number, scan.number);
        fill(_Field.holder, _holder, scan.holder);
        fill(_Field.details, _details, scan.details);
        final expires = scan.expiresOn;
        if (expires != null &&
            expires != _expiresOn &&
            (_expiresOn == null || _aiFilled.contains(_Field.expiry))) {
          _expiresOn = expires;
          _aiFilled.add(_Field.expiry);
          filled++;
        }
      });
      HapticFeedback.mediumImpact();
      VaultIsland.show(
        filled == 0
            ? 'Nothing new to fill in'
            : 'Obsidia filled in $filled ${filled == 1 ? 'field' : 'fields'}'
                  ' · check them',
        tone: filled == 0 ? IslandTone.info : IslandTone.success,
      );
    } on AiUnavailable catch (e) {
      if (id != _scanId) return;
      VaultIsland.show(
        auto ? "Couldn't read the card: ${e.message}" : e.message,
        tone: IslandTone.error,
      );
    } on Object {
      if (id != _scanId) return;
      VaultIsland.show(
        "Couldn't reach Obsidia · fill it in yourself",
        tone: IslandTone.error,
      );
    } finally {
      if (mounted && id == _scanId) setState(() => _reading = false);
    }
  }

  Future<void> _pickExpiry() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresOn ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(now.year - 30),
      lastDate: DateTime(now.year + 50),
      helpText: 'Expires on',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: AppColors.ink,
            onPrimary: AppColors.onInk,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    _touched(_Field.expiry);
    setState(() => _expiresOn = picked);
  }

  Future<void> _save() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);
    final router = GoRouter.of(context);

    try {
      final saved = await ref
          .read(walletControllerProvider.notifier)
          .save(
            existing: _existing,
            kind: _kind,
            title: _title.text,
            holder: _holder.text,
            number: _number.text,
            expiresOn: _expiresOn,
            details: _details.text,
            front: _front,
            back: _back,
            isFavorite: _favorite,
          );
      if (!mounted) return;

      if (_isEdit) {
        router.pop();
        VaultIsland.show('Changes saved');
      } else {
        // Land in the wallet with the new card open on top.
        router.go(AppRoutes.wallet);
        router.push(AppRoutes.cardView(saved.id!));
        VaultIsland.show('Card added to your wallet');
      }
    } on Object {
      if (!mounted) return;
      setState(() => _saving = false);
      VaultIsland.show("Couldn't save this card", tone: IslandTone.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasPhoto = _front != null || _back != null;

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
                        _isEdit ? 'Edit card' : 'New card',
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
                    const FieldLabel('Photos', optional: true),
                    Row(
                      spacing: AppSpacing.md,
                      children: [
                        Expanded(
                          child: CardPhotoSlot(
                            label: 'Front',
                            photo: _front,
                            scanning: _reading,
                            onPick: () => _pick(back: false),
                            onRemove: () => _removePhoto(back: false),
                          ),
                        ),
                        Expanded(
                          child: CardPhotoSlot(
                            label: 'Back',
                            photo: _back,
                            scanning: _reading,
                            onPick: () => _pick(back: true),
                            onRemove: () => _removePhoto(back: true),
                          ),
                        ),
                      ],
                    ),
                    if (CardReader.available) ...[
                      const SizedBox(height: AppSpacing.md),
                      if (hasPhoto)
                        _ReadButton(
                          busy: _reading,
                          scanned: _scanned,
                          onPressed: _reading ? _cancelScan : _scan,
                        )
                      else
                        const _ScanHint(),
                    ],
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Type'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final kind in CardKind.values)
                          FilterPill(
                            label: kind.label,
                            icon: CardKindIcon.of(kind),
                            active: _kind == kind,
                            onTap: () => setState(() {
                              _kind = kind;
                              _kindChosen = true;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Name', optional: true),
                    AppTextField(
                      controller: _title,
                      onChanged: (_) => _touched(_Field.title),
                      hint: 'Defaults to "${_kind.label}"',
                      prefixIcon: Icons.title_rounded,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Number', optional: true),
                    AppTextField(
                      controller: _number,
                      onChanged: (_) => _touched(_Field.number),
                      secret: true,
                      obscured: false,
                      hint: 'Card, ID or document number',
                      prefixIcon: Icons.numbers_rounded,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Name on card', optional: true),
                    AppTextField(
                      controller: _holder,
                      onChanged: (_) => _touched(_Field.holder),
                      hint: 'As printed',
                      prefixIcon: Icons.person_outline_rounded,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Expires', optional: true),
                    _DateField(
                      date: _expiresOn,
                      onTap: _pickExpiry,
                      onClear: () {
                        _touched(_Field.expiry);
                        setState(() => _expiresOn = null);
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    const FieldLabel('Other details', optional: true),
                    AppTextField(
                      controller: _details,
                      onChanged: (_) => _touched(_Field.details),
                      hint:
                          'One per line, e.g.\n'
                          'Date of birth: 1990-05-02\n'
                          'Issued: 2021-03-01',
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      minLines: 3,
                      maxLines: 10,
                    ),
                    const SizedBox(height: AppSpacing.lg + 4),
                    FavoriteToggle(
                      value: _favorite,
                      onChanged: (value) => setState(() => _favorite = value),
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
                  label: _isEdit ? 'Save changes' : 'Add to wallet',
                  icon: Icons.check_rounded,
                  onPressed: _valid && !_saving && !_reading ? _save : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fields of the form Obsidia can fill in.
enum _Field { title, number, holder, details, expiry }

/// Obsidia's scan: working (tap to stop), or ready to read again.
class _ReadButton extends StatelessWidget {
  const _ReadButton({
    required this.busy,
    required this.scanned,
    required this.onPressed,
  });

  final bool busy;
  final bool scanned;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Pressable(
      onTap: onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: busy ? AppColors.ink : AppColors.background,
          border: Border.all(color: busy ? AppColors.ink : AppColors.border),
        ),
        child: Row(
          children: [
            ObsidiaBadge(size: 36, onDark: busy),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    busy
                        ? 'Obsidia is reading your card…'
                        : scanned
                        ? 'Scan again'
                        : 'Fill in with Obsidia',
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: busy ? AppColors.onInk : AppColors.ink,
                    ),
                  ),
                  Text(
                    busy
                        ? 'Tap to stop and fill it in yourself'
                        : 'Reads the photos with Gemini or OpenAI',
                    style: text.bodySmall?.copyWith(
                      color: busy
                          ? AppColors.onInkMuted
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (busy)
              const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: AppColors.onInk,
                ),
              )
            else
              Icon(
                scanned ? Icons.refresh_rounded : Icons.auto_awesome_rounded,
                size: 20,
                color: AppColors.ink,
              ),
          ],
        ),
      ),
    );
  }
}

/// Before any photo: what happens once one is taken.
class _ScanHint extends StatelessWidget {
  const _ScanHint();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.auto_awesome_rounded,
          size: 16,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Photo the front and back, and Obsidia fills in the rest.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Tappable field showing the chosen date, with a clear button.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.date,
    required this.onTap,
    required this.onClear,
  });

  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final date = this.date;

    return Pressable(
      scale: 0.99,
      onTap: onTap,
      child: Container(
        height: 56,
        padding: const EdgeInsets.only(left: 16, right: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(
              Icons.event_outlined,
              size: 20,
              color: date == null ? AppColors.textMuted : AppColors.ink,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                date == null ? 'No expiry date' : RelativeDate.long(date),
                style: text.bodyLarge?.copyWith(
                  color: date == null ? AppColors.textMuted : AppColors.ink,
                  fontWeight: date == null ? null : FontWeight.w600,
                ),
              ),
            ),
            if (date != null)
              IconButton(
                tooltip: 'Clear the date',
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Camera or photos, for one side of the card. With [offerSkip] (straight
/// after the front), there's also a way out for cards without a back.
class _PhotoSourceSheet extends StatelessWidget {
  const _PhotoSourceSheet({required this.side, this.offerSkip = false});

  final String side;
  final bool offerSkip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppSheet(
      children: [
        Text(
          offerSkip ? 'Now the $side' : 'Photo the $side',
          style: text.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          offerSkip
              ? 'Obsidia reads both sides together.'
              : 'Lay the card flat in good light. It’s encrypted when you save.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        SheetOptionTile(
          icon: Icons.photo_camera_rounded,
          color: AppColors.ink,
          title: 'Take a photo',
          subtitle: 'Straight into the vault',
          onTap: () => Navigator.pop(context, ImageSource.camera),
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        SheetOptionTile(
          icon: Icons.photo_library_rounded,
          color: AppColors.ink,
          title: 'Choose from gallery',
          subtitle: 'A photo or scan you already have',
          onTap: () => Navigator.pop(context, ImageSource.gallery),
        ),
        if (offerSkip) ...[
          const SizedBox(height: AppSpacing.sm + 2),
          SheetOptionTile(
            icon: Icons.skip_next_rounded,
            color: AppColors.ink,
            title: 'No back side',
            subtitle: 'Read just the front',
            onTap: () => Navigator.pop(context),
          ),
        ],
      ],
    );
  }
}
