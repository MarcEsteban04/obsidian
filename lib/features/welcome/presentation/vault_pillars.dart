import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// The three things Obsidian keeps safe, as presented on the welcome screen.
class VaultPillar {
  const VaultPillar({
    required this.word,
    required this.label,
    required this.icon,
    required this.color,
  });

  /// Lower-case noun that completes "Guard your …".
  final String word;
  final String label;
  final IconData icon;
  final Color color;
}

const vaultPillars = [
  VaultPillar(
    word: 'links',
    label: 'Links',
    icon: Icons.link_rounded,
    color: AppColors.links,
  ),
  VaultPillar(
    word: 'memories',
    label: 'Memories',
    icon: Icons.photo_library_rounded,
    color: AppColors.memories,
  ),
  VaultPillar(
    word: 'passwords',
    label: 'Credentials',
    icon: Icons.key_rounded,
    color: AppColors.credentials,
  ),
];
