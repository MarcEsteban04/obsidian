import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_page.dart';

class LinksScreen extends StatelessWidget {
  const LinksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionPage(
      title: 'Links',
      subtitle: 'Bookmarks worth keeping forever.',
      icon: Icons.link_rounded,
      color: AppColors.links,
      emptyTitle: 'No links yet',
      emptyMessage:
          'Save articles, docs and sites you never want to lose, '
          'each with a note to remember why.',
    );
  }
}
