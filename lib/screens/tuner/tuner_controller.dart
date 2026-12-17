import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../audio/controllers/practice_tools.dart';
import '../../audio/music/pitch_math.dart';
import '../../teacher/models/audio_frame.dart';
import '../../teacher/services/audio_capture_service.dart';
import 'tuner_engine.dart';
import 'tunings.dart';

/// Listens to the microphone and keeps one steady [TunerReading].
///
/// Headless: the screen, the dock or a test drives it the same way.
///
/// ```dart
/// final tuner = TunerController();
/// await tuner.start();            // asks for the microphone
/// tuner.setTuning(Tunings.dropD); // null for chromatic
/// tuner.reading?.cents;           // negative = flat
/// await tuner.stop();
/// ```
class TunerController extends ChangeNotifier {
  TunerController({
    AudioCaptureService? audio,
    PracticeTools? tools,
    Tuning? tuning = Tunings.standard,
    double a4 = PitchMath.a4,
    int Function()? nowMs,
  }) : _audio = audio,
       _tools = tools,
       _engine = TunerEngine(tuning: tuning, a4: a4),
       _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);

  AudioCaptureService? _audio;
  final PracticeTools? _tools;
  final TunerEngine _engine;
  final int Function() _nowMs;
  StreamSubscription<AudioFrame>? _subscription;

  bool _listening = false;
  bool _starting = false;
  String? _error;
  TunerReading? _reading;
  int _lastNotifyMs = 0;
  int _ignoreUntilMs = 0;
  int _inTuneRun = 0;
  final Set<int> _tuned = <int>{};

  bool get listening => _listening;
  bool get starting => _starting;
  String? get error => _error;

  /// The current steady reading, or null when nothing is sounding.
  TunerReading? get reading => _reading;

  /// The tuning being tuned to; null means chromatic.
  Tuning? get tuning => _engine.tuning;
  double get a4 => _engine.a4;

  /// The string the player locked, or null when it follows the sound.
  int? get lockedString => _engine.lockedString;

  /// Strings that have held "in tune" for about a third of a second.
  Set<int> get tunedStrings => Set<int>.unmodifiable(_tuned);

  void setTuning(Tuning? value) {
    _engine
      ..tuning = value
      ..lockedString = null
      ..reset();
    _tuned.clear();
    _reading = null;
    notifyListeners();
  }

  void setA4(double hz) {
    _engine
      ..a4 = hz.clamp(400.0, 480.0).toDouble()
      ..reset();
    _tuned.clear();
    _reading = null;
    notifyListeners();
  }

  /// Locks onto [string] (0 = lowest) or follows the sound again with null.
  void lock(int? string) {
    _engine
      ..lockedString = string
      ..reset();
    _reading = null;
    notifyListeners();
  }

  /// Plays the open string [string] of the current tuning as a reference.
  Future<void> playReference(int string) async {
    final t = tuning;
    final tools = _tools;
    if (t == null || tools == null) return;
    // The microphone would hear the speaker; ignore it while it rings.
    _ignoreUntilMs = _nowMs() + 1800;
    _engine.reset();
    _reading = null;
    await tools.chords.playNote(t.midi[string]);
    notifyListeners();
  }

  Future<void> start() async {
    if (_listening || _starting) return;
    _starting = true;
    _error = null;
    notifyListeners();
    final audio = _audio ??= createAudioCaptureService();
    final ok = await audio.start();
    _starting = false;
    _listening = ok;
    _error = ok ? null : (audio.lastError ?? 'unavailable');
    if (ok) {
      _subscription = audio.frames.listen(_onFrame);
      _tools?.setTunerListening(true);
    }
    notifyListeners();
  }

  Future<void> stop() async {
    if (!_listening && !_starting) return;
    await _subscription?.cancel();
    _subscription = null;
    await _audio?.stop();
    _listening = false;
    _reading = null;
    _engine.reset();
    _tools?.setTunerListening(false);
    notifyListeners();
  }

  /// Feeds one block of microphone audio. Public so tests can drive it.
  void onFrame(AudioFrame frame) => _onFrame(frame);

  void _onFrame(AudioFrame frame) {
    final now = _nowMs();
    if (now < _ignoreUntilMs) return;
    final reading = _engine.feed(frame.samples, frame.sampleRate);
    _track(reading);
    // At most ~20 repaints a second; the engine itself already smooths.
    final changed = !_same(reading, _reading);
    _reading = reading;
    if (changed && now - _lastNotifyMs >= 50) {
      _lastNotifyMs = now;
      notifyListeners();
    }
  }

  bool _same(TunerReading? a, TunerReading? b) =>
      a == null && b == null ||
      (a != null &&
          b != null &&
          (a.cents - b.cents).abs() < 0.4 &&
          a.stringIndex == b.stringIndex &&
          a.holding == b.holding &&
          a.inTune == b.inTune &&
          a.midi == b.midi);

  void _track(TunerReading? r) {
    final s = r?.stringIndex;
    if (r != null && r.inTune && !r.holding && s != null) {
      if (++_inTuneRun >= 8) _tuned.add(s);
    } else {
      _inTuneRun = 0;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _audio?.dispose();
    _tools?.setTunerListening(false);
    super.dispose();
  }
}
