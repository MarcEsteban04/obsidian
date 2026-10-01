import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether a screen has taken over the bottom of the shell (e.g. the photo
/// selection bar), so the floating nav should step aside.
final navBarHiddenProvider = NotifierProvider<NavBarHidden, bool>(
  NavBarHidden.new,
);

class NavBarHidden extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool hidden) => state = hidden;
}
