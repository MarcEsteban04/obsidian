import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_page.dart';

class MemoriesScreen extends StatelessWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionPage(
      title: 'Memories',
      subtitle: 'The photos that mean the most.',
      icon: Icons.photo_library_rounded,
      color: AppColors.memories,
      emptyTitle: 'No memories yet',
      emptyMessage:
          'Tuck away the photos you treasure, kept apart from your '
          'gallery and locked behind your PIN.',
    );
  }
}
