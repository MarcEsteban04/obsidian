import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_date.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/circle_icon_button.dart';
import '../../../core/widgets/copy_icon_button.dart';
import '../../../core/widgets/favorite_button.dart';
import '../../../core/widgets/filter_pill.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/wallet_controller.dart';
import '../domain/expiry_words.dart';
import '../domain/wallet_card.dart';
import 'card_actions.dart';
import 'widgets/card_face.dart';
import 'widgets/flip_card.dart';

/// One card: its photos (tap to turn over), and every number and detail
/// a tap from the clipboard. The number stays masked until revealed.
class CardViewScreen extends ConsumerStatefulWidget {
  const CardViewScreen({super.key, required this.cardId});

  final int cardId;

  static const revealFor = Duration(seconds: 60);

  @override
  ConsumerState<CardViewScreen> createState() => _CardViewScreenState();
}

class _CardViewScreenState extends ConsumerState<CardViewScreen> {
  bool _showBack = false;
  bool _revealed = false;
  Timer? _hideTimer;

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _toggleReveal() {
    HapticFeedback.selectionClick();
    _hideTimer?.cancel();
    setState(() => _revealed = !_revealed);
    if (_revealed) {
      _hideTimer = Timer(CardViewScreen.revealFor, () {
        if (mounted) setState(() => _revealed = false);
      });
    }
  }

  void _flip() {
    HapticFeedback.selectionClick();
    setState(() => _showBack = !_showBack);
  }

  Future<void> _delete(WalletCard card) async {
    if (await CardActions.delete(context, ref, card) && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final card = ref
        .watch(walletControllerProvider)
        .value
        ?.where((c) => c.id == widget.cardId)
        .firstOrNull;
    if (card == null) {
      return const AppBackground(child: SizedBox.expand());
    }

    final now = DateTime.now();
    final front = card.frontFileId;
    final back = card.backFileId;
    final showBack = _showBack && back != null;
    final expiry = card.expiryAt(now);
    final expiryWords = ExpiryWords.of(card, now);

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
                  spacing: AppSpacing.sm,
                  children: [
                    CircleIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => context.pop(),
                    ),
                    const Spacer(),
                    CircleIconButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit card',
                      onPressed: () =>
                          context.push(AppRoutes.cardEdit(card.id!)),
                    ),
                    CircleIconButton(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Delete card',
                      onPressed: () => _delete(card),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.xl,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  children: [
                    GestureDetector(
                      onTap: back == null ? null : _flip,
                      child: FlipCard(
                        showBack: showBack,
                        front: front == null
                            ? CardFace(card: card, now: now)
                            : CardPhotoFrame(fileId: front),
                        back: back == null
                            ? null
                            : CardPhotoFrame(fileId: back),
                      ),
                    ),
                    if (back != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 8,
                        children: [
                          FilterPill(
                            label: 'Front',
                            active: !showBack,
                            onTap: () => setState(() => _showBack = false),
                          ),
                          FilterPill(
                            label: 'Back',
                            active: showBack,
                            onTap: () => setState(() => _showBack = true),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            card.title,
                            style: text.headlineMedium?.copyWith(
                              fontSize: 30,
                              height: 1.15,
                            ),
                          ),
                        ),
                        FavoriteButton(
                          size: 28,
                          isFavorite: card.isFavorite,
                          onPressed: () => ref
                              .read(walletControllerProvider.notifier)
                              .toggleFavorite(card),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: card.kind.label),
                          if (expiryWords != null) ...[
                            const TextSpan(text: ' · '),
                            TextSpan(
                              text: expiryWords,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: switch (expiry) {
                                  CardExpiry.expired => AppColors.danger,
                                  CardExpiry.soon => AppColors.ink,
                                  _ => null,
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _Fields(
                      card: card,
                      revealed: _revealed,
                      onReveal: _toggleReveal,
                    ),
                  ],
                ),
              ),
              if (card.photos.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.sm,
                    AppSpacing.page,
                    AppSpacing.lg,
                  ),
                  child: PrimaryButton(
                    label: 'Show full screen',
                    icon: Icons.fullscreen_rounded,
                    onPressed: () => context.push(
                      AppRoutes.cardShow(card.id!, back: showBack),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Number, name, expiry and details, each with a copy button.
class _Fields extends StatelessWidget {
  const _Fields({
    required this.card,
    required this.revealed,
    required this.onReveal,
  });

  final WalletCard card;
  final bool revealed;
  final VoidCallback onReveal;

  /// "Date of birth: 1990-05-02" splits into a label and a value.
  static (String?, String) _split(String line) {
    final colon = line.indexOf(':');
    if (colon <= 0 || colon > 32 || colon == line.length - 1) {
      return (null, line);
    }
    return (line.substring(0, colon).trim(), line.substring(colon + 1).trim());
  }

  @override
  Widget build(BuildContext context) {
    final expires = card.expiresOn;
    final rows = <Widget>[
      if (card.number.isNotEmpty)
        _FieldRow(
          label: 'Number',
          value: revealed ? card.number : card.maskedNumber,
          mono: true,
          trailing: IconButton(
            tooltip: revealed ? 'Hide number' : 'Show number',
            onPressed: onReveal,
            icon: Icon(
              revealed
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ),
          onCopy: () => CardActions.copy(card.number, label: 'Number copied'),
        ),
      if (card.holder.isNotEmpty)
        _FieldRow(
          label: 'Name on card',
          value: card.holder,
          onCopy: () => CardActions.copy(card.holder, label: 'Name copied'),
        ),
      if (expires != null)
        _FieldRow(
          label: 'Expires',
          value: RelativeDate.long(expires),
          onCopy: () => CardActions.copy(
            '${expires.year}-${expires.month.toString().padLeft(2, '0')}-'
            '${expires.day.toString().padLeft(2, '0')}',
            label: 'Date copied',
          ),
        ),
      for (final line in card.detailLines)
        if (_split(line) case (final label, final value))
          _FieldRow(
            label: label,
            value: value,
            onCopy: () => CardActions.copy(value, label: 'Copied'),
          ),
    ];

    if (rows.isEmpty) {
      return Text(
        'No details yet. Tap Edit to add the number or expiry date.',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: AppColors.surface,
      ),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.border,
              ),
            row,
          ],
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.label,
    required this.value,
    required this.onCopy,
    this.mono = false,
    this.trailing,
  });

  final String? label;
  final String value;
  final Future<void> Function() onCopy;
  final bool mono;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final label = this.label;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null)
                  Text(
                    label,
                    style: text.labelMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                Text(
                  value,
                  style: text.bodyLarge?.copyWith(
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    letterSpacing: mono ? 1.2 : null,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
          CopyIconButton(tooltip: 'Copy', onCopy: onCopy),
        ],
      ),
    );
  }
}
