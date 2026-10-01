import 'dart:math';

/// Which character sets a generated password may use.
class PasswordRecipe {
  const PasswordRecipe({
    this.length = 20,
    this.uppercase = true,
    this.lowercase = true,
    this.digits = true,
    this.symbols = true,
  });

  final int length;
  final bool uppercase;
  final bool lowercase;
  final bool digits;
  final bool symbols;

  int get enabledSets =>
      [uppercase, lowercase, digits, symbols].where((on) => on).length;

  PasswordRecipe copyWith({
    int? length,
    bool? uppercase,
    bool? lowercase,
    bool? digits,
    bool? symbols,
  }) {
    return PasswordRecipe(
      length: length ?? this.length,
      uppercase: uppercase ?? this.uppercase,
      lowercase: lowercase ?? this.lowercase,
      digits: digits ?? this.digits,
      symbols: symbols ?? this.symbols,
    );
  }
}

/// Random passwords from a cryptographically secure source.
abstract final class PasswordGenerator {
  static const minLength = 8;
  static const maxLength = 64;

  static const upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const lower = 'abcdefghijklmnopqrstuvwxyz';
  static const digitChars = '0123456789';
  static const symbolChars = r'!@#$%^&*()-_=+[]{};:,.?/~';

  static final _random = Random.secure();

  /// Guarantees at least one character from every enabled set.
  static String generate(PasswordRecipe recipe) {
    final sets = [
      if (recipe.uppercase) upper,
      if (recipe.lowercase) lower,
      if (recipe.digits) digitChars,
      if (recipe.symbols) symbolChars,
    ];
    if (sets.isEmpty) return '';

    final all = sets.join();
    final chars = [
      for (final set in sets) set[_random.nextInt(set.length)],
      for (var i = sets.length; i < recipe.length; i++)
        all[_random.nextInt(all.length)],
    ]..shuffle(_random);
    return chars.join();
  }
}
