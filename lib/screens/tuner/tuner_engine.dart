import 'dart:math' as math;
import 'dart:typed_data';

import '../../audio/music/pitch_math.dart';
import '../../teacher/analysis/pitch_detector.dart';
import 'tunings.dart';

/// What the tuner shows for one moment.
class TunerReading {
  const TunerReading({
    required this.hz,
    required this.midi,
    required this.noteName,
    required this.octave,
    required this.cents,
    required this.clarity,
    required this.inTune,
    required this.holding,
    this.stringIndex,
    this.harmonicShift = 0,
  });

  /// Smoothed frequency.
  final double hz;

  /// Nearest equal-tempered note.
  final int midi;
  final String noteName;
  final int octave;

  /// Distance to the target, in cents. The target is the string in string
  /// mode and the nearest note in chromatic mode. Negative = flat.
  final double cents;
  final double clarity;
  final bool inTune;

  /// True once the string has stopped sounding; the last reading is kept on
  /// screen for a moment instead of vanishing the instant the sound fades.
  final bool holding;

  /// Which string of the tuning this is closest to (0 = lowest); null in
  /// chromatic mode.
  final int? stringIndex;

  /// The detector heard this many octaves above the string (a strong second
  /// harmonic); the cents are already corrected for it.
  final int harmonicShift;

  bool get isFlat => cents < -TunerEngine.inTuneEnter;
  bool get isSharp => cents > TunerEngine.inTuneEnter;
}

/// Turns microphone samples into steady tuner readings.
///
/// A tuner that flickers is useless, so the raw detector output goes through
/// several layers before anything reaches the screen:
///
///  * estimates with a weak periodicity are thrown away;
///  * a median over the last seven estimates removes single-frame octave slips;
///  * the pitch is then smoothed in cents, but a real change of note (more
///    than ~80 cents, held for three estimates) snaps straight to the new
///    pitch rather than gliding there;
///  * a string is only changed when another one is clearly closer or has
///    been for several estimates in a row;
///  * when the sound fades the last reading is held for 0.8 s;
///  * "in tune" has hysteresis (enter at 3 cents, leave at 6).
class TunerEngine {
  TunerEngine({this.tuning = Tunings.standard, this.a4 = PitchMath.a4});

  /// The string set to tune to. Null means chromatic: any note.
  Tuning? tuning;
  double a4;

  /// Force one string (0 = lowest) instead of picking the nearest.
  int? lockedString;

  static const double inTuneEnter = 3;
  static const double inTuneLeave = 6;
  static const int holdMs = 800;

  int _rate = 0;
  int _decimation = 1;
  PitchDetector? _detector;
  final List<double> _buffer = <double>[];
  double _carry = 0;
  int _carryCount = 0;
  int _clock = 0; // ms of audio consumed

  final List<double> _recent = <double>[]; // recent midi (fractional)
  double? _smoothed;
  int _changeVotes = 0;
  double? _changeTarget;
  int? _stringIndex;
  int _stringVotes = 0;
  int? _stringCandidate;
  bool _inTune = false;
  int _lastGoodMs = -100000;
  double _lastClarity = 0;
  TunerReading? _last;

  /// Estimates produced so far (for tests and diagnostics).
  int estimates = 0;

  void reset() {
    _buffer.clear();
    _recent.clear();
    _smoothed = null;
    _changeVotes = 0;
    _changeTarget = null;
    _stringIndex = null;
    _stringVotes = 0;
    _stringCandidate = null;
    _inTune = false;
    _carry = 0;
    _carryCount = 0;
    _last = null;
    _lastGoodMs = -100000;
  }

  /// Feeds [samples] and returns the latest reading, or null when there is
  /// nothing to show.
  TunerReading? feed(Float32List samples, int sampleRate) {
    if (sampleRate != _rate) {
      _rate = sampleRate;
      _decimation = math.max(1, (sampleRate / 24000).round());
      _detector = PitchDetector(
        sampleRate: sampleRate ~/ _decimation,
        minHz: 60,
        maxHz: 1100,
        threshold: 0.12,
        silenceRms: 0.003,
      );
      _buffer.clear();
    }
    final detector = _detector!;
    final effRate = _rate / _decimation;
    _append(samples);
    final hop = (effRate * 0.02).round();
    while (_buffer.length >= detector.frameSize) {
      final estimate = detector.estimate(_buffer);
      _buffer.removeRange(0, hop);
      _clock += 20;
      estimates++;
      _consume(estimate);
    }
    // Never let a slow consumer build a backlog: stay near real time.
    if (_buffer.length > detector.frameSize * 4) {
      _buffer.removeRange(0, _buffer.length - detector.frameSize * 2);
    }
    return current;
  }

  /// The reading as of the audio consumed so far.
  TunerReading? get current {
    final last = _last;
    if (last == null) return null;
    final age = _clock - _lastGoodMs;
    if (age > holdMs + 1200) return null;
    if (age > 150) {
      return TunerReading(
        hz: last.hz,
        midi: last.midi,
        noteName: last.noteName,
        octave: last.octave,
        cents: last.cents,
        clarity: last.clarity,
        inTune: last.inTune && age <= holdMs,
        holding: true,
        stringIndex: last.stringIndex,
        harmonicShift: last.harmonicShift,
      );
    }
    return last;
  }

  void _append(Float32List samples) {
    if (_decimation == 1) {
      _buffer.addAll(samples);
      return;
    }
    for (final s in samples) {
      _carry += s;
      if (++_carryCount == _decimation) {
        _buffer.add(_carry / _decimation);
        _carry = 0;
        _carryCount = 0;
      }
    }
  }

  void _consume(PitchEstimate? estimate) {
    final minClarity = _smoothed == null ? 0.82 : 0.7;
    if (estimate == null || estimate.clarity < minClarity) return;
    final midi = PitchMath.hzToMidi(estimate.frequency, reference: a4);
    _lastClarity = estimate.clarity;

    // A jump of more than a few semitones is either a new note or an octave
    // slip. Collect votes before believing it.
    final base = _smoothed;
    if (base != null && (midi - base).abs() > 0.8) {
      if (_changeTarget != null && (midi - _changeTarget!).abs() < 0.8) {
        _changeVotes++;
      } else {
        _changeTarget = midi;
        _changeVotes = 1;
      }
      if (_changeVotes < 3) return;
      // Confirmed: a new note. Start over from it.
      _recent.clear();
      _smoothed = null;
      _inTune = false;
      _stringIndex = null;
      _changeVotes = 0;
      _changeTarget = null;
    } else {
      _changeVotes = 0;
      _changeTarget = null;
    }

    _recent.add(midi);
    if (_recent.length > 7) _recent.removeAt(0);
    final sorted = List<double>.of(_recent)..sort();
    final median = sorted[sorted.length ~/ 2];
    // Wait for two agreeing estimates before showing anything.
    if (_smoothed == null && _recent.length < 2) return;
    _smoothed = _smoothed == null
        ? median
        : _smoothed! + 0.25 * (median - _smoothed!);
    _lastGoodMs = _clock;
    _last = _buildReading(_smoothed!);
  }

  TunerReading _buildReading(double midi) {
    final hz = PitchMath.midiToHz(midi, reference: a4);
    final nearest = midi.round();
    final t = tuning;
    double cents;
    int? stringIndex;
    var shift = 0;
    if (t == null) {
      cents = (midi - nearest) * 100;
    } else {
      final pick = _pickString(t, hz);
      stringIndex = pick.$1;
      cents = pick.$2;
      shift = pick.$3;
    }
    if (_inTune ? cents.abs() > inTuneLeave : cents.abs() <= inTuneEnter) {
      _inTune = !_inTune;
    }
    return TunerReading(
      hz: hz,
      midi: nearest,
      noteName: PitchMath.noteName(nearest),
      octave: nearest ~/ 12 - 1,
      cents: cents,
      clarity: _lastClarity,
      inTune: _inTune,
      holding: false,
      stringIndex: stringIndex,
      harmonicShift: shift,
    );
  }

  /// Chooses the string being tuned: (index, cents, octave shift).
  ///
  /// A phone microphone often hears the second harmonic of a low string
  /// louder than its fundamental. An octave up (or two) is therefore treated
  /// as the same string, with a small preference for the fundamental.
  (int, double, int) _pickString(Tuning t, double hz) {
    (int, double, int) score(int s) {
      final open = t.hzOf(s, a4: a4);
      var bestCents = double.infinity;
      var bestShift = 0;
      var bestScore = double.infinity;
      for (final k in <int>[0, 1, -1, 2]) {
        final c = PitchMath.cents(hz, open * math.pow(2, k));
        final sc = c.abs() + (k == 0 ? 0 : 20);
        if (sc < bestScore) {
          bestScore = sc;
          bestCents = c;
          bestShift = k;
        }
      }
      return (s, bestCents, bestShift);
    }

    final locked = lockedString;
    if (locked != null) {
      _stringIndex = locked;
      return score(locked);
    }
    var best = score(0);
    for (var s = 1; s < t.midi.length; s++) {
      final c = score(s);
      if (c.$2.abs() + (c.$3 == 0 ? 0 : 20) <
          best.$2.abs() + (best.$3 == 0 ? 0 : 20)) {
        best = c;
      }
    }
    final current = _stringIndex;
    if (current == null || current >= t.midi.length) {
      _stringIndex = best.$1;
      return best;
    }
    if (best.$1 == current) {
      _stringCandidate = null;
      _stringVotes = 0;
      return best;
    }
    // Another string is closer. Switch only when it is clearly closer, or has
    // been for a few estimates in a row.
    final cur = score(current);
    final margin =
        (cur.$2.abs() + (cur.$3 == 0 ? 0 : 20)) -
        (best.$2.abs() + (best.$3 == 0 ? 0 : 20));
    if (_stringCandidate == best.$1) {
      _stringVotes++;
    } else {
      _stringCandidate = best.$1;
      _stringVotes = 1;
    }
    if (margin > 30 || _stringVotes >= 4) {
      _stringIndex = best.$1;
      _stringCandidate = null;
      _stringVotes = 0;
      return best;
    }
    return cur;
  }
}
