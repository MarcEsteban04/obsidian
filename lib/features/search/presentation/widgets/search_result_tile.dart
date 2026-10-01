import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/pressable.dart';

/// One search hit, with the matching part of its title in bold.
class SearchResultTile extends StatelessWidget {
  const SearchResultTile({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.query,
    required this.onTap,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final base = text.titleSmall?.copyWith(
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
    );

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: AppColors.background,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    _highlight(
                      title,
                      query,
                      base,
                      base?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  /// [source] with each occurrence of [query] in [strong].
  static TextSpan _highlight(
    String source,
    String query,
    TextStyle? normal,
    TextStyle? strong,
  ) {
    final lower = source.toLowerCase();
    final q = query.toLowerCase();
    final spans = <TextSpan>[];
    var start = 0;
    while (q.isNotEmpty) {
      final at = lower.indexOf(q, start);
      if (at < 0) break;
      if (at > start) spans.add(TextSpan(text: source.substring(start, at)));
      spans.add(
        TextSpan(text: source.substring(at, at + q.length), style: strong),
      );
      start = at + q.length;
    }
    if (start < source.length) {
      spans.add(TextSpan(text: source.substring(start)));
    }
    // A title with no match (the hit was elsewhere) reads at full weight.
    return TextSpan(
      style: spans.length == 1 && start == 0 ? strong : normal,
      children: spans,
    );
  }
}

/// Small grey (or ink) square with an icon, for hits without a picture.
class SearchIconTile extends StatelessWidget {
  const SearchIconTile({super.key, required this.icon, this.inverted = false});

  final IconData icon;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: inverted ? AppColors.ink : AppColors.surface,
      ),
      child: Icon(
        icon,
        size: 21,
        color: inverted ? AppColors.onInk : AppColors.ink,
      ),
    );
  }
}

/// "Links 3" heading above a group of hits.
class SearchSectionLabel extends StatelessWidget {
  const SearchSectionLabel({
    super.key,
    required this.title,
    required this.count,
  });

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Text(
          title,
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: text.labelLarge?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
