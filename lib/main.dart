import 'package:flutter/material.dart';

import 'core/app.dart';
import 'data/content/chord_library.dart';
import 'data/local/local_store.dart';
import 'audio/controllers/practice_tools.dart';
import 'audio/controllers/wake_lock.dart';
import 'audio/practice_tool_bridge.dart';
import 'music/keep_awake.dart';
import 'music/practice_tool.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final chordLibrary = await ChordLibrary.loadFromAsset();
  // The dock drives the tools through this registry, which is also the only
  // holder of the wake lock -- the audio side has its own and stands down with
  // NoWakeLock, because two holders race each other and leave the screen lit
  // after the last tool stops.
  final tools = PracticeToolRegistry(keepAwake: wakelockKeepAwake);
  PracticeTools.configure(wakeLock: const NoWakeLock());
  // Hands the real tuner, metronome, tanpura, chord and pattern controllers to
  // the dock, and keeps Sa flowing both ways so the tanpura and the fretboard
  // can never be on different Sas.
  registerPracticeTools(tools);
  runApp(
    App(store: PrefsLocalStore(), chordLibrary: chordLibrary, tools: tools),
  );
}
