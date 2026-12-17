import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/strumming_pattern.dart';
import '../../music/taal.dart';
import '../engine/audio_backend.dart';
import '../engine/lookahead_scheduler.dart';
import '../engine/sound_bank.dart';
import '../music/rhythm.dart';

/// A pattern to strum over the click, with the chord to play on each bar.
class StrumConfig {
  const StrumConfig({
    required this.pattern,
    required this.chords,
    this.gain = 0.9,
  });

  final StrummingPattern pattern;

  /// One chord per bar (cycled); each is the sounding notes low to high.
  final List<List<int>> chords;
  final double gain;
}

/// Metronome, count-in, time signatures and taal, optionally with a strum.
///
/// Headless: it needs only an [AudioBackend], no widget. A screen, a dock or
/// a test drives it the same way. It keeps running when the screen that
/// started it is closed, because it is owned by `PracticeTools`.
class MetronomeController extends ChangeNotifier {
  MetronomeController({
    required this.backend,
    required this.bank,
    int Function()? nowMicros,
  }) : _scheduler = LookaheadScheduler(backend),
       _nowMicros = nowMicros ?? (() => DateTime.now().microsecondsSinceEpoch);

  final AudioBackend backend;
  final SoundBank bank;
  final LookaheadScheduler _scheduler;
  final int Function() _nowMicros;
  final TapTempo _tap = TapTempo();

  static const double minBpm = 20;
  static const double maxBpm = 320;

  double _bpm = 100;
  RhythmCycle _meter = Meters.fourFour;
  int _subdivision = 1;
  int _countInBars = 0;
  double _volume = 0.9;
  bool _accents = true;
  bool _click = true;
  StrumConfig? _strum;

  bool _running = false;
  bool _starting = false;
  int _beat = -1;
  int _sub = 0;
  int _slot = -1;
  int _bar = 0;
  bool _inCountIn = false;
  int _countInBeat = 0;
  Timer? _poll;

  double get bpm => _bpm;
  RhythmCycle get meter => _meter;
  int get subdivision => _subdivision;

  /// 0 = no count-in, 1 or 2 bars.
  int get countInBars => _countInBars;
  double get volume => _volume;
  bool get accents => _accents;
  bool get clickEnabled => _click;
  StrumConfig? get strum => _strum;

  bool get running => _running;

  /// Beat (matra) under the listener within the cycle, -1 when idle or in
  /// the count-in.
  int get beat => _beat;
  int get sub => _sub;

  /// Eighth-note slot of the strumming pattern, -1 when none.
  int get slot => _slot;
  bool get inCountIn => _inCountIn;

  /// Bar of the cycle being heard (which chord of a progression).
  int get bar => _bar;

  /// 1-based count-in beat being heard.
  int get countInBeat => _countInBeat;

  LookaheadScheduler get scheduler => _scheduler;

  /// Beats of one count-in bar: the bar length, or four for a taal.
  int get countInBeatsPerBar =>
      _meter.classical ? 4 : _meter.beats.clamp(1, 12);

  void setBpm(double value) {
    final v = value.clamp(minBpm, maxBpm).toDouble();
    if (v == _bpm) return;
    _bpm = v;
    _apply();
  }

  void nudgeBpm(double delta) => setBpm(_bpm + delta);

  /// Registers a tap. The second tap onward sets the tempo.
  void tap() {
    final bpm = _tap.tap(_nowMicros());
    if (bpm != null) setBpm(bpm.roundToDouble());
  }

  void setMeter(RhythmCycle value) {
    if (value.id == _meter.id) return;
    _meter = value;
    _apply(keepPosition: false);
  }

  void setSubdivision(int value) {
    final v = value.clamp(1, 4);
    if (v == _subdivision) return;
    _subdivision = v;
    _apply(keepPosition: false);
  }

  void setCountInBars(int value) {
    _countInBars = value.clamp(0, 2);
    notifyListeners();
  }

  void setVolume(double value) {
    _volume = value.clamp(0.0, 1.0);
    _apply();
  }

  void setAccents(bool value) {
    _accents = value;
    _apply();
  }

  void setClickEnabled(bool value) {
    _click = value;
    _apply();
  }

  /// Puts a strumming pattern on the click, or removes it with null. The
  /// time signature follows the pattern (4/4 or 3/4).
  Future<void> setStrum(StrumConfig? value) async {
    _strum = value;
    if (value != null) {
      final meter = value.pattern.beatsPerBar == 3
          ? Meters.threeFour
          : Meters.fourFour;
      if (meter.id != _meter.id) {
        _meter = meter;
        _subdivision = 2;
      }
      if (_subdivision < 2) _subdivision = 2;
      await _loadStrumBuffers(value);
    }
    _apply(keepPosition: false);
  }

  Future<void> _loadStrumBuffers(StrumConfig strum) async {
    for (final chord in strum.chords) {
      await bank.ensureChord(SoundBank.chordKey(chord), chord);
    }
  }

  RhythmSequence _build({bool withCountIn = false}) {
    final strum = _strum;
    return RhythmBuilder.build(
      meter: _meter,
      bpm: _bpm,
      subdivision: _subdivision,
      countInBeats: withCountIn ? _countInBars * countInBeatsPerBar : 0,
      volume: _volume,
      accents: _accents,
      clickEnabled: _click,
      strum: strum == null
          ? null
          : StrumLayer(
              pattern: strum.pattern,
              chordIds: <String>[
                for (final c in strum.chords) SoundBank.chordKey(c),
              ],
              gain: strum.gain,
            ),
    );
  }

  void _apply({bool keepPosition = true}) {
    if (_running) _scheduler.update(_build(), keepPosition: keepPosition);
    notifyListeners();
  }

  Future<void> start() async {
    if (_running || _starting) return;
    _starting = true;
    try {
      if (!await backend.init()) return;
      await bank.ensureClicks();
      final strum = _strum;
      if (strum != null) await _loadStrumBuffers(strum);
      _scheduler.start(_build(withCountIn: true));
      _running = true;
      _poll = Timer.periodic(const Duration(milliseconds: 16), (_) => _sync());
      notifyListeners();
    } finally {
      _starting = false;
    }
  }

  void stop() {
    if (!_running) return;
    _poll?.cancel();
    _poll = null;
    _scheduler.stop();
    _running = false;
    // A strumming pattern belongs to the run that asked for it.
    _strum = null;
    _beat = -1;
    _sub = 0;
    _slot = -1;
    _bar = 0;
    _inCountIn = false;
    notifyListeners();
  }

  Future<void> toggle() => _running ? Future<void>.sync(stop) : start();

  void _sync() {
    final pos = _scheduler.positionAt();
    if (pos == null) return;
    final step = pos.step;
    final countIn = pos.inCountIn;
    final cb = countIn
        ? (pos.absolute ~/ _scheduler.sequence!.stepsPerBeat) + 1
        : 0;
    if (step.beat == _beat &&
        step.sub == _sub &&
        countIn == _inCountIn &&
        step.slot == _slot &&
        step.bar == _bar &&
        cb == _countInBeat) {
      return;
    }
    _beat = step.beat;
    _sub = step.sub;
    _slot = step.slot;
    _bar = step.bar;
    _inCountIn = countIn;
    _countInBeat = cb;
    notifyListeners();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _scheduler.stop();
    super.dispose();
  }
}
