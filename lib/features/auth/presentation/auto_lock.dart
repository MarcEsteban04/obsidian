import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';

/// Locks the vault when the app returns from the background after [timeout].
class AutoLock extends ConsumerStatefulWidget {
  const AutoLock({super.key, required this.child});

  static const timeout = Duration(seconds: 30);

  static int _suspensions = 0;

  /// Runs [task] without auto-locking, for flows that briefly leave the
  /// app on purpose (the photo picker, the camera).
  static Future<T> suspendDuring<T>(Future<T> Function() task) async {
    _suspensions++;
    try {
      return await task();
    } finally {
      _suspensions--;
    }
  }

  final Widget child;

  @override
  ConsumerState<AutoLock> createState() => _AutoLockState();
}

class _AutoLockState extends ConsumerState<AutoLock> {
  late final AppLifecycleListener _listener;
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onHide: () => _hiddenAt = DateTime.now(),
      onShow: () {
        final hiddenAt = _hiddenAt;
        _hiddenAt = null;
        if (hiddenAt != null &&
            AutoLock._suspensions == 0 &&
            DateTime.now().difference(hiddenAt) >= AutoLock.timeout) {
          ref.read(authControllerProvider.notifier).lock();
        }
      },
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
