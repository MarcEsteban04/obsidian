import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_page.dart';

class PasswordsScreen extends StatelessWidget {
  const PasswordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SectionPage(
      title: 'Passwords',
      subtitle: 'Every login, one locked drawer.',
      icon: Icons.key_rounded,
      color: AppColors.passwords,
      emptyTitle: 'No passwords yet',
      emptyMessage:
          'Store usernames, passwords and notes for your accounts. '
          'They never leave this phone.',
    );
  }
}
