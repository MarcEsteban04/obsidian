import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// One tab in the floating bottom navigation.
class NavDestination {
  const NavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;

  /// Tint for the active indicator, matching the section's accent.
  final Color color;
}

/// Tab order here must match the shell route's branch order.
const navDestinations = [
  NavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    color: AppColors.accentBright,
  ),
  NavDestination(
    label: 'Links',
    icon: Icons.link_rounded,
    activeIcon: Icons.link_rounded,
    color: AppColors.links,
  ),
  NavDestination(
    label: 'Memories',
    icon: Icons.photo_library_outlined,
    activeIcon: Icons.photo_library_rounded,
    color: AppColors.memories,
  ),
  NavDestination(
    label: 'Passwords',
    icon: Icons.key_outlined,
    activeIcon: Icons.key_rounded,
    color: AppColors.passwords,
  ),
];
