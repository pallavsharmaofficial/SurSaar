import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on. A port so tests need no platform channel.
abstract class WakeLockPort {
  Future<void> enable();
  Future<void> disable();
}

class PlatformWakeLock implements WakeLockPort {
  const PlatformWakeLock();

  @override
  Future<void> enable() async {
    try {
      await WakelockPlus.enable();
    } catch (_) {}
  }

  @override
  Future<void> disable() async {
    try {
      await WakelockPlus.disable();
    } catch (_) {}
  }
}

/// Holds nothing. Both halves of the app grew a wake lock: this one, and the
/// dock's registry, which is the only thing that knows about every tool and is
/// already wired in main.dart. Two holders means two enables and two disables
/// racing each other, and the screen staying lit after the last tool stops.
/// So the registry keeps it and the audio side stands down.
class NoWakeLock implements WakeLockPort {
  const NoWakeLock();

  @override
  Future<void> enable() async {}

  @override
  Future<void> disable() async {}
}
