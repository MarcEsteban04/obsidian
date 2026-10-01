import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/security/password_generator.dart';
import '../../../../core/security/secure_clipboard.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/filter_pill.dart';
import '../../../../core/widgets/glass_sheet.dart';
import '../../../../core/widgets/glow_button.dart';
import 'colored_password.dart';
import '../../../../core/widgets/strength_meter.dart';

/// Builds a random password to taste. Pops with the chosen password.
class PasswordGeneratorSheet extends StatefulWidget {
  const PasswordGeneratorSheet({super.key});

  static Future<String?> show(BuildContext context) {
    return showGlassSheet<String>(
      context,
      builder: (_) => const PasswordGeneratorSheet(),
    );
  }

  @override
  State<PasswordGeneratorSheet> createState() => _PasswordGeneratorSheetState();
}

class _PasswordGeneratorSheetState extends State<PasswordGeneratorSheet> {
  PasswordRecipe _recipe = const PasswordRecipe();
  late String _password = PasswordGenerator.generate(_recipe);
  int _spins = 0;
  bool _copied = false;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  void _regenerate() {
    setState(() {
      _password = PasswordGenerator.generate(_recipe);
      _spins++;
    });
  }

  void _update(PasswordRecipe recipe) {
    // Keep at least one character set switched on.
    if (recipe.enabledSets == 0) {
      HapticFeedback.heavyImpact();
      return;
    }
    HapticFeedback.selectionClick();
    _recipe = recipe;
    _regenerate();
  }

  Future<void> _copy() async {
    await SecureClipboard.copySecret(_password);
    HapticFeedback.selectionClick();
    _copiedTimer?.cancel();
    setState(() => _copied = true);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return GlassSheet(
      children: [
        Text('Generate password', style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Random, unique, and impossible to guess.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white.withValues(alpha: 0.04),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: ColoredPassword(
                  _password,
                  key: ValueKey(_password),
                  fontSize: 19,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              StrengthMeter(password: _password),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _ToolButton(
                label: 'Regenerate',
                icon: AnimatedRotation(
                  turns: _spins / 2,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutBack,
                  child: const Icon(Icons.refresh_rounded, size: 19),
                ),
                onTap: _regenerate,
              ),
            ),
            Expanded(
              child: _ToolButton(
                label: _copied ? 'Copied' : 'Copy',
                icon: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 19,
                ),
                onTap: _copy,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Text(
              'Length',
              style: text.labelLarge?.copyWith(color: AppColors.textSecondary),
            ),
            const Spacer(),
            Text(
              '${_recipe.length}',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        Slider(
          value: _recipe.length.toDouble(),
          min: PasswordGenerator.minLength.toDouble(),
          max: PasswordGenerator.maxLength.toDouble(),
          divisions: PasswordGenerator.maxLength - PasswordGenerator.minLength,
          onChanged: (value) {
            if (value.round() == _recipe.length) return;
            HapticFeedback.selectionClick();
            _recipe = _recipe.copyWith(length: value.round());
            _regenerate();
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterPill(
              label: 'A–Z',
              active: _recipe.uppercase,
              color: AppColors.accentBright,
              onTap: () =>
                  _update(_recipe.copyWith(uppercase: !_recipe.uppercase)),
            ),
            FilterPill(
              label: 'a–z',
              active: _recipe.lowercase,
              color: AppColors.accentBright,
              onTap: () =>
                  _update(_recipe.copyWith(lowercase: !_recipe.lowercase)),
            ),
            FilterPill(
              label: '0–9',
              active: _recipe.digits,
              color: AppColors.links,
              onTap: () => _update(_recipe.copyWith(digits: !_recipe.digits)),
            ),
            FilterPill(
              label: '!@#',
              active: _recipe.symbols,
              color: AppColors.memories,
              onTap: () => _update(_recipe.copyWith(symbols: !_recipe.symbols)),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        GlowButton(
          label: 'Use this password',
          icon: Icons.check_rounded,
          glow: false,
          onPressed: () => Navigator.pop(context, _password),
        ),
      ],
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: IconTheme(
            data: const IconThemeData(color: AppColors.accentBright),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                icon,
                const SizedBox(width: 8),
                Text(label, style: Theme.of(context).textTheme.labelLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
