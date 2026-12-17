import 'dart:math' as math;
import 'dart:typed_data';

import '../music/pitch_math.dart';
import 'karplus_strong.dart';

/// Strummed chords made of plucked strings.
class StrumSynth {
  StrumSynth({this.rate = KarplusStrong.sampleRate});

  final int rate;
  final Map<String, Float32List> _plucks = <String, Float32List>{};

  /// Total frames held by the pluck cache, to keep memory bounded.
  int get cachedFrames =>
      _plucks.values.fold<int>(0, (sum, b) => sum + b.length);

  void clearCache() => _plucks.clear();

  Float32List _note(int midi, double decay, double brightness) {
    final key = '$midi/$decay/$brightness';
    return _plucks.putIfAbsent(
      key,
      () => KarplusStrong.pluck(
        hz: PitchMath.midiToHz(midi),
        seconds: decay * 0.9 + 0.1,
        rate: rate,
        decaySec: decay,
        brightness: brightness,
        pluckPosition: 0.2,
        seed: 100 + midi,
      ),
    );
  }

  /// One strum of [midiNotes] (low to high).
  ///
  /// A downstroke sweeps low to high a little slower and louder; an upstroke
  /// sweeps back faster and lighter, as with a real pick.
  Float32List strum(List<int> midiNotes, {required bool down}) {
    if (midiNotes.isEmpty) return Float32List(1);
    final notes = down ? midiNotes : midiNotes.reversed.toList();
    final spacing = ((down ? 0.011 : 0.007) * rate).round();
    final decay = down ? 1.6 : 1.0;
    final level = down ? 1.0 : 0.72;
    final body = _note(notes.first, decay, 0.6).length;
    final out = Float32List(body + spacing * notes.length);
    for (var i = 0; i < notes.length; i++) {
      final pluck = _note(notes[i], decay, down ? 0.62 : 0.72);
      final start = i * spacing;
      // Higher strings are quieter in the mix so a strum is not shrill.
      final g = level * (0.9 - 0.04 * i) / math.sqrt(notes.length);
      for (var j = 0; j < pluck.length && start + j < out.length; j++) {
        out[start + j] += pluck[j] * g;
      }
    }
    _softLimit(out);
    return out;
  }

  /// A muted, percussive chop.
  Float32List mute({List<int> midiNotes = const <int>[45, 52, 57, 60]}) {
    final len = (rate * 0.09).round();
    final out = Float32List(len);
    for (var i = 0; i < midiNotes.length; i++) {
      final pluck = KarplusStrong.pluck(
        hz: PitchMath.midiToHz(midiNotes[i]),
        seconds: 0.09,
        rate: rate,
        decaySec: 0.05,
        brightness: 0.3,
        seed: 300 + i,
      );
      for (var j = 0; j < len; j++) {
        out[j] += pluck[j] * 0.45;
      }
    }
    _softLimit(out);
    return out;
  }

  /// A single plucked note, for the tuner reference tone and the fretboard.
  Float32List note(int midi, {double seconds = 2.2}) => KarplusStrong.pluck(
    hz: PitchMath.midiToHz(midi),
    seconds: seconds,
    rate: rate,
    decaySec: seconds * 0.9,
    brightness: 0.6,
    pluckPosition: 0.2,
    seed: 500 + midi,
    amplitude: 1.4,
  );

  static void _softLimit(Float32List buffer) {
    var peak = 0.0;
    for (final v in buffer) {
      peak = math.max(peak, v.abs());
    }
    if (peak > 0.9) {
      final k = 0.9 / peak;
      for (var i = 0; i < buffer.length; i++) {
        buffer[i] *= k;
      }
    }
    // Avoid a click at the very end of the buffer.
    final fade = math.min(buffer.length ~/ 8, 200);
    for (var i = 0; i < fade; i++) {
      buffer[buffer.length - 1 - i] *= i / fade;
    }
  }
}
