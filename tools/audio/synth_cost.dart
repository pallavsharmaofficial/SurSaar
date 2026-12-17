// Prints what the synthesis costs: render time and memory for the tanpura
// loop and a chord strum, and the pitch error of the plucked strings.
//
//   dart run tools/audio/synth_cost.dart
import 'dart:io';
import 'dart:math' as math;

import 'package:sursaar/audio/music/pitch_math.dart';
import 'package:sursaar/audio/synth/karplus_strong.dart';
import 'package:sursaar/audio/synth/strum_synth.dart';
import 'package:sursaar/audio/synth/tanpura.dart';
import 'package:sursaar/teacher/analysis/pitch_detector.dart';

void main() {
  final detector = PitchDetector(sampleRate: 44100, minHz: 60, maxHz: 1500);
  stdout.writeln(
    'Karplus-Strong pitch error (cents), measured with the YIN detector:',
  );
  for (final midi in <int>[40, 45, 50, 55, 59, 64, 69, 76]) {
    final hz = PitchMath.midiToHz(midi);
    final p = KarplusStrong.pluck(hz: hz, seconds: 1, decaySec: 2);
    final est = detector.estimate(p.sublist(8820))!;
    stdout.writeln(
      '  ${PitchMath.noteWithOctave(midi).padRight(4)} '
      '${hz.toStringAsFixed(2).padLeft(7)} Hz  '
      '${PitchMath.cents(est.frequency, hz).toStringAsFixed(2).padLeft(6)} c',
    );
  }
  for (final cycle in <double>[5.6, 11.2]) {
    final w = Stopwatch()..start();
    final loop = TanpuraSynth.renderLoop(
      TanpuraSpec(saHz: 146.83, cycleSec: cycle),
    );
    stdout.writeln(
      'tanpura loop ${cycle}s: ${w.elapsedMilliseconds} ms to render, '
      '${loop.length} samples, ${(loop.length * 4 / 1024).round()} KB as float32, '
      '${(loop.length * 2 / 1024).round()} KB as 16-bit',
    );
  }
  final s = StrumSynth();
  final w = Stopwatch()..start();
  final g = s.strum(<int>[43, 47, 50, 55, 59, 67], down: true);
  final down = w.elapsedMilliseconds;
  w.reset();
  s.strum(<int>[43, 47, 50, 55, 59, 67], down: false);
  stdout.writeln(
    'G strum: $down ms first render (cold), ${w.elapsedMilliseconds} ms '
    'the other direction (notes cached), ${g.length} samples',
  );
  var peak = 0.0;
  for (final v in g) {
    peak = math.max(peak, v.abs());
  }
  stdout.writeln('G strum peak: ${peak.toStringAsFixed(2)}');
}
