import 'package:flutter/widgets.dart';

import 'music_context.dart';

/// The five tools the practice dock puts one tap away.
enum PracticeToolId {
  tuner('/tuner', transport: false),
  metronome('/metronome', transport: true),
  tanpura('/tanpura', transport: true),
  chords('/chords', transport: false),
  patterns('/patterns', transport: false);

  const PracticeToolId(this.route, {required this.transport});

  /// Where the tool's full screen lives.
  final String route;

  /// Transport tools keep sounding while you do something else (a click, a
  /// drone), so the dock starts and stops them in place. The others are
  /// screens you go to.
  final bool transport;
}

/// What the dock needs from a practice tool.
///
/// The dock never reaches into a tool's internals. A tool tells the dock if
/// it is running and how to describe itself in a few characters, and the dock
/// tells the tool to start, stop, or follow a change of Sa.
///
/// Implementations must be [Listenable] and call their listeners whenever
/// [isRunning] or [summary] change.
abstract class PracticeTool implements Listenable {
  PracticeToolId get id;

  /// True while the tool is producing sound or listening.
  bool get isRunning;

  /// Short, language neutral status shown beside the tool while it runs:
  /// `80 BPM`, `Sa D`, `E A D G B E`. Null when there is nothing to say.
  String? get summary;

  /// Starts with the tool's last settings. Must be safe to call when already
  /// running and must not throw if the platform refuses (no audio permission);
  /// in that case it simply leaves [isRunning] false.
  Future<void> start();

  /// Stops immediately. Safe to call when already stopped.
  Future<void> stop();

  /// Called once on registration and again whenever the system, Sa or A4
  /// changes, so the tanpura retunes, the tuner moves its reference, and
  /// fretboards relabel. May be called while running.
  void applyMusicContext(MusicContext context);
}

/// A stand-in that behaves like a transport tool so the dock, the tests and
/// the web build work before the real controllers exist. It makes no sound.
class PlaceholderPracticeTool extends ChangeNotifier implements PracticeTool {
  PlaceholderPracticeTool(this.id);

  @override
  final PracticeToolId id;

  bool _running = false;
  MusicContext _context = const MusicContext();

  /// The context last passed to [applyMusicContext].
  MusicContext get musicContext => _context;

  @override
  bool get isRunning => _running;

  @override
  String? get summary {
    switch (id) {
      case PracticeToolId.metronome:
        return '80 BPM';
      case PracticeToolId.tanpura:
        return _context.isClassical
            ? 'Sa ${_context.sa.westernName}'
            : _context.sa.westernName;
      case PracticeToolId.tuner:
      case PracticeToolId.chords:
      case PracticeToolId.patterns:
        return null;
    }
  }

  @override
  Future<void> start() async {
    if (_running) return;
    _running = true;
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    if (!_running) return;
    _running = false;
    notifyListeners();
  }

  @override
  void applyMusicContext(MusicContext context) {
    _context = context;
    notifyListeners();
  }
}

/// Keeps the screen awake while [awake] is true. The app wires this to
/// `wakelock_plus`; tests pass a recorder.
typedef KeepAwake = Future<void> Function(bool awake);

/// The set of practice tools the dock drives.
///
/// It starts with a [PlaceholderPracticeTool] for every id. The tool
/// controllers register themselves with [register] (replacing the
/// placeholder) and may also register the widget to show at the tool's route.
class PracticeToolRegistry extends ChangeNotifier {
  PracticeToolRegistry({KeepAwake? keepAwake, MusicContext? context})
    : _keepAwake = keepAwake,
      _context = context ?? const MusicContext() {
    for (final id in PracticeToolId.values) {
      register(PlaceholderPracticeTool(id));
    }
  }

  final KeepAwake? _keepAwake;
  final Map<PracticeToolId, PracticeTool> _tools =
      <PracticeToolId, PracticeTool>{};
  final Map<PracticeToolId, WidgetBuilder> _screens =
      <PracticeToolId, WidgetBuilder>{};
  MusicContext _context;
  bool _awake = false;

  MusicContext get musicContext => _context;

  PracticeTool tool(PracticeToolId id) => _tools[id]!;

  /// Tools that are running now, in dock order.
  List<PracticeTool> get running => <PracticeTool>[
    for (final id in PracticeToolId.values)
      if (_tools[id]?.isRunning ?? false) _tools[id]!,
  ];

  bool get anyRunning => running.isNotEmpty;

  /// Installs [tool], replacing whatever was registered for its id.
  void register(PracticeTool tool, {WidgetBuilder? screen}) {
    final old = _tools[tool.id];
    old?.removeListener(_onToolChanged);
    _tools[tool.id] = tool;
    tool.addListener(_onToolChanged);
    if (screen != null) _screens[tool.id] = screen;
    tool.applyMusicContext(_context);
    _onToolChanged();
  }

  /// The screen registered for [id], or null for the built in placeholder.
  WidgetBuilder? screenFor(PracticeToolId id) => _screens[id];

  /// Pushes a new Sa / system / A4 to every tool.
  void applyMusicContext(MusicContext context) {
    if (context == _context) return;
    _context = context;
    for (final t in _tools.values) {
      t.applyMusicContext(context);
    }
    notifyListeners();
  }

  /// Starts a stopped tool or stops a running one.
  Future<void> toggle(PracticeToolId id) async {
    final t = tool(id);
    if (t.isRunning) {
      await t.stop();
    } else {
      await t.start();
    }
  }

  Future<void> stopAll() async {
    for (final t in running) {
      await t.stop();
    }
  }

  void _onToolChanged() {
    final awake = anyRunning;
    if (awake != _awake) {
      _awake = awake;
      final keep = _keepAwake;
      if (keep != null) {
        keep(awake).catchError((Object _) {});
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    for (final t in _tools.values) {
      t.removeListener(_onToolChanged);
    }
    super.dispose();
  }
}
