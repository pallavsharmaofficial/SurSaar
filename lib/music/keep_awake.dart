import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while a practice tool runs (`PracticeToolRegistry`
/// calls this when the first tool starts and when the last one stops).
Future<void> wakelockKeepAwake(bool awake) =>
    WakelockPlus.toggle(enable: awake);
