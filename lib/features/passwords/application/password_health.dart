import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/password_strength.dart';
import '../domain/password_entry.dart';
import 'passwords_controller.dart';

/// Security overview of the saved logins.
class PasswordHealth {
  const PasswordHealth({
    required this.total,
    required this.weakIds,
    required this.reuseCounts,
  });

  final int total;
  final Set<int> weakIds;

  /// For each login sharing its password with others: how many others.
  final Map<int, int> reuseCounts;

  int get weakCount => weakIds.length;
  int get reusedCount => reuseCounts.length;

  bool isWeak(PasswordEntry e) => weakIds.contains(e.id);
  bool isReused(PasswordEntry e) => reuseCounts.containsKey(e.id);
  bool needsAttention(PasswordEntry e) => isWeak(e) || isReused(e);

  int get attentionCount => {...weakIds, ...reuseCounts.keys}.length;
}

final passwordHealthProvider = Provider<PasswordHealth>((ref) {
  final entries = ref.watch(passwordsControllerProvider).value ?? const [];

  final byPassword = <String, List<int>>{};
  for (final e in entries) {
    byPassword.putIfAbsent(e.password, () => []).add(e.id!);
  }

  return PasswordHealth(
    total: entries.length,
    weakIds: {
      for (final e in entries)
        if (e.strength == PasswordStrength.weak) e.id!,
    },
    reuseCounts: {
      for (final ids in byPassword.values)
        if (ids.length > 1)
          for (final id in ids) id: ids.length - 1,
    },
  );
});
