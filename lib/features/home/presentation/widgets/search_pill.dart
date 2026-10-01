import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';

/// Looks like a search field; opens the vault search screen.
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Search your vault',
      excludeSemantics: true,
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            color: AppColors.surface,
          ),
          child: Row(
            spacing: 12,
            children: [
              const Icon(Icons.search_rounded, color: AppColors.ink, size: 22),
              Expanded(
                child: Text(
                  'Search links, logins, notes…',
                  style: text.bodyLarge?.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
