import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../music/music_context.dart';
import '../music/practice_tool.dart';
import '../screens/chords/chords_screen.dart';
import '../screens/metronome/metronome_screen.dart';
import '../screens/patterns/patterns_screen.dart';
import '../screens/tanpura/tanpura_screen.dart';
import '../screens/tuner/tuner_controller.dart';
import '../screens/tuner/tuner_screen.dart';
import 'controllers/practice_tools.dart';

/// Plugs the practice tools into the dock's `PracticeToolRegistry`.
///
/// ```dart
/// registerPracticeTools(registry);      // once, at start-up
/// ```
///
/// After this the dock can start, stop and read each tool, the registry's
/// music context (Sa, system, A4) drives the tanpura and the fretboard, and
/// a change of Sa made on one of the practice screens is sent back to the
/// registry so the shell stays the single source of truth.
PracticeTools registerPracticeTools(
  PracticeToolRegistry registry, {
  PracticeTools? tools,
}) {
  final t = tools ?? PracticeTools.instance;
  t.sa.onContextChanged = registry.applyMusicContext;
  final tuner = TunerController(tools: t);
  registry
    ..register(
      MetronomePracticeTool(t),
      screen: (_) => MetronomeScreen(tools: t),
    )
    ..register(TanpuraPracticeTool(t), screen: (_) => TanpuraScreen(tools: t))
    ..register(
      TunerPracticeTool(t, tuner),
      screen: (_) => TunerScreen(tools: t, controller: tuner),
    )
    ..register(ChordsPracticeTool(t), screen: (_) => ChordsScreen(tools: t))
    ..register(
      PatternsPracticeTool(t),
      screen: (_) => PatternsScreen(tools: t),
    );
  return t;
}

abstract class _ForwardingTool extends ChangeNotifier implements PracticeTool {
  _ForwardingTool(this.tools, List<Listenable> sources) {
    for (final s in sources) {
      s.addListener(notifyListeners);
    }
    _sources = sources;
  }

  final PracticeTools tools;
  late final List<Listenable> _sources;

  @override
  void applyMusicContext(MusicContext context) =>
      tools.sa.applyMusicContext(context);

  @override
  void dispose() {
    for (final s in _sources) {
      s.removeListener(notifyListeners);
    }
    super.dispose();
  }
}

class MetronomePracticeTool extends _ForwardingTool {
  MetronomePracticeTool(PracticeTools tools)
    : super(tools, <Listenable>[tools.metronome]);

  @override
  PracticeToolId get id => PracticeToolId.metronome;
  @override
  bool get isRunning => tools.metronome.running;
  @override
  String? get summary => '${tools.metronome.bpm.round()} BPM';
  @override
  Future<void> start() => tools.metronome.start();
  @override
  Future<void> stop() async => tools.metronome.stop();
}

class TanpuraPracticeTool extends _ForwardingTool {
  TanpuraPracticeTool(PracticeTools tools)
    : super(tools, <Listenable>[tools.tanpura, tools.sa]);

  @override
  PracticeToolId get id => PracticeToolId.tanpura;
  @override
  bool get isRunning => tools.tanpura.running;
  @override
  String? get summary => tools.sa.system == MusicSystem.classical
      ? 'Sa ${tools.sa.saLabel}'
      : tools.sa.saLabel;
  @override
  Future<void> start() => tools.tanpura.start();
  @override
  Future<void> stop() async => tools.tanpura.stop();
}

class TunerPracticeTool extends _ForwardingTool {
  TunerPracticeTool(PracticeTools tools, this.tuner)
    : super(tools, <Listenable>[tuner]);

  final TunerController tuner;

  @override
  PracticeToolId get id => PracticeToolId.tuner;
  @override
  bool get isRunning => tuner.listening;
  @override
  String? get summary => tuner.tuning?.noteNames.join(' ');
  @override
  Future<void> start() => tuner.start();
  @override
  Future<void> stop() => tuner.stop();
  @override
  void applyMusicContext(MusicContext context) {
    super.applyMusicContext(context);
    if ((tuner.a4 - context.a4).abs() > 0.01) tuner.setA4(context.a4);
  }
}

class ChordsPracticeTool extends _ForwardingTool {
  ChordsPracticeTool(PracticeTools tools)
    : super(tools, <Listenable>[tools.sa]);

  @override
  PracticeToolId get id => PracticeToolId.chords;
  @override
  bool get isRunning => false;
  @override
  String? get summary => tools.sa.capo == 0 ? null : 'Capo ${tools.sa.capo}';
  @override
  Future<void> start() async {}
  @override
  Future<void> stop() async {}
}

class PatternsPracticeTool extends _ForwardingTool {
  PatternsPracticeTool(PracticeTools tools)
    : super(tools, <Listenable>[tools.metronome]);

  @override
  PracticeToolId get id => PracticeToolId.patterns;
  @override
  bool get isRunning =>
      tools.metronome.running && tools.metronome.strum != null;
  @override
  String? get summary =>
      isRunning ? '${tools.metronome.bpm.round()} BPM' : null;
  @override
  Future<void> start() async {}
  @override
  Future<void> stop() async => tools.metronome.stop();
}
