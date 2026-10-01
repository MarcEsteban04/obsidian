import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/vault_island.dart';
import '../features/auth/presentation/auto_lock.dart';
import 'router.dart';

class ObsidianApp extends ConsumerWidget {
  const ObsidianApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Obsidian',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: ref.watch(routerProvider),
      // The island floats above every route, sheets included.
      builder: (context, child) => AutoLock(child: IslandHost(child: child!)),
    );
  }
}
