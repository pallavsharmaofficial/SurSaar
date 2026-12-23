import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sursaar/audio/music/pitch_math.dart';
import 'package:sursaar/audio/synth/karplus_strong.dart';
import 'package:sursaar/screens/tuner/tuner_engine.dart';
import 'package:sursaar/screens/tuner/tunings.dart';
import 'package:sursaar/teacher/analysis/pitch_detector.dart';

/// A plucked-string-like tone at [hz] with [centsOff] error: harmonics with
/// the given weights, exponential decay.
Float32List tone(
  double hz,
  int rate,
  double seconds, {
  double centsOff = 0,
  List<double> harmonics = const <double>[1, 0.6, 0.35, 0.2],
}) {
  final f = hz * math.pow(2, centsOff / 1200);
  final n = (rate * seconds).round();
  final out = Float32List(n);
  for (var i = 0; i < n; i++) {
    final t = i / rate;
    var s = 0.0;
    for (var h = 0; h < harmonics.length; h++) {
      s += harmonics[h] * math.sin(2 * math.pi * f * (h + 1) * t);
    }
    out[i] = 0.35 * s / harmonics.length * math.exp(-t * 0.9);
  }
  return out;
}

/// Feeds [signal] in microphone-sized chunks; returns every reading.
List<TunerReading?> run(
  TunerEngine engine,
  Float32List signal,
  int rate, {
  int chunk = 1024,
}) {
  final out = <TunerReading?>[];
  for (var i = 0; i < signal.length; i += chunk) {
    final end = math.min(signal.length, i + chunk);
    out.add(engine.feed(Float32List.sublistView(signal, i, end), rate));
  }
  return out;
}

void main() {
  group('pitch detector on synthesised tones at known frequencies', () {
    for (final rate in <int>[22050, 44100, 48000]) {
      final detector = PitchDetector(sampleRate: rate, minHz: 60, maxHz: 1100);
      for (final hz in <double>[
        73.42,
        82.41,
        110,
        146.83,
        196,
        246.94,
        329.63,
        440,
        659.26,
        880,
      ]) {
        test('${hz.toStringAsFixed(2)} Hz at $rate Hz sampling', () {
          final est = detector.estimate(tone(hz, rate, 0.5));
          expect(est, isNotNull);
          expect(PitchMath.cents(est!.frequency, hz).abs(), lessThan(2.5));
        });
      }
    }

    test('silence and noise give no pitch', () {
      final detector = PitchDetector(sampleRate: 44100, minHz: 60, maxHz: 1100);
      expect(detector.estimate(Float32List(8000)), isNull);
      final rng = math.Random(4);
      final noise = Float32List.fromList(
        List<double>.generate(8000, (_) => (rng.nextDouble() - 0.5) * 0.4),
      );
      final est = detector.estimate(noise);
      expect(est == null || est.clarity < 0.7, isTrue);
    });
  });

  group('tuner engine', () {
    for (final rate in <int>[22050, 44100, 48000]) {
      test(
        'standard tuning, every string, $rate Hz: right string, right cents',
        () {
          for (var s = 0; s < 6; s++) {
            final engine = TunerEngine();
            final hz = Tunings.standard.hzOf(s);
            final r = run(
              engine,
              tone(hz, rate, 1.0, centsOff: 14),
              rate,
            ).last!;
            expect(r.stringIndex, s, reason: 'string $s');
            expect(r.cents, closeTo(14, 2.5), reason: 'string $s');
            expect(r.inTune, isFalse);
          }
        },
      );
    }

    test('flat and sharp are signed', () {
      var e = TunerEngine();
      var r = run(e, tone(110, 44100, 1, centsOff: -22), 44100).last!;
      expect(r.cents, closeTo(-22, 2.5));
      expect(r.isFlat, isTrue);
      e = TunerEngine();
      r = run(e, tone(110, 44100, 1, centsOff: 22), 44100).last!;
      expect(r.isSharp, isTrue);
    });

    test('a string that is on pitch reads in tune', () {
      final r = run(TunerEngine(), tone(196, 44100, 1), 44100).last!;
      expect(r.inTune, isTrue);
      expect(r.noteName, 'G');
      expect(r.octave, 3);
    });

    test('alternate tunings: drop D, open G, half step down', () {
      TunerReading read(Tuning t, int string, {double off = 9}) {
        final e = TunerEngine(tuning: t);
        return run(
          e,
          tone(t.hzOf(string), 44100, 1, centsOff: off),
          44100,
        ).last!;
      }

      final dropD = read(Tunings.dropD, 0);
      expect(dropD.stringIndex, 0);
      expect(dropD.noteName, 'D');
      expect(dropD.cents, closeTo(9, 2.5));

      final openG = read(Tunings.openG, 1); // G2
      expect(openG.stringIndex, 1);
      expect(openG.noteName, 'G');
      expect(read(Tunings.openG, 5).noteName, 'D'); // the high string is D4

      for (var s = 0; s < 6; s++) {
        final r = read(Tunings.halfStepDown, s, off: -7);
        expect(r.stringIndex, s);
        expect(r.cents, closeTo(-7, 2.5));
      }
      expect(read(Tunings.halfStepDown, 0).noteName, 'D#');
    });

    test(
      'low E played while in drop D is two semitones sharp of the target',
      () {
        final e = TunerEngine(tuning: Tunings.dropD);
        final r = run(e, tone(82.41, 44100, 1), 44100).last!;
        expect(r.stringIndex, 0);
        expect(r.cents, closeTo(200, 6));
      },
    );

    test('chromatic mode names any note', () {
      final e = TunerEngine(tuning: null);
      final r = run(
        e,
        tone(PitchMath.midiToHz(61), 44100, 1, centsOff: -11),
        44100,
      ).last!;
      expect(r.noteName, 'C#');
      expect(r.octave, 4);
      expect(r.stringIndex, isNull);
      expect(r.cents, closeTo(-11, 2.5));
    });

    test('A4 calibration: 432 Hz is in tune when a4 = 432', () {
      final e = TunerEngine(tuning: null, a4: 432);
      final r = run(e, tone(432, 44100, 1), 44100).last!;
      expect(r.noteName, 'A');
      expect(r.inTune, isTrue);
    });

    test('a weak fundamental (a phone microphone) does not fool it', () {
      final weak = tone(
        82.41,
        44100,
        1.2,
        harmonics: const <double>[0.25, 1, 0.6, 0.3],
        centsOff: 8,
      );
      final r = run(TunerEngine(), weak, 44100).last!;
      expect(r.stringIndex, 0);
      expect(r.cents, closeTo(8, 3));
    });

    test('settles fast: a first reading within 150 ms of the pluck', () {
      const rate = 44100;
      final engine = TunerEngine();
      final signal = tone(110, rate, 1);
      var firstMs = -1;
      for (var i = 0; i < signal.length; i += 512) {
        final r = engine.feed(
          Float32List.sublistView(signal, i, math.min(signal.length, i + 512)),
          rate,
        );
        if (r != null && firstMs < 0) {
          firstMs = ((i + 512) * 1000 / rate).round();
        }
      }
      expect(firstMs, inInclusiveRange(0, 150));
    });

    test('does not flicker: a held note stays within 1.5 cents', () {
      const rate = 44100;
      final engine = TunerEngine();
      final readings = run(
        engine,
        tone(146.83, rate, 2.5, centsOff: 5),
        rate,
        chunk: 512,
      ).whereType<TunerReading>().toList();
      final settled = readings.skip(readings.length ~/ 3).toList();
      final cents = settled.map((r) => r.cents).toList();
      final mean = cents.reduce((a, b) => a + b) / cents.length;
      final worst = cents.map((c) => (c - mean).abs()).reduce(math.max);
      expect(worst, lessThan(1.5));
      expect(settled.every((r) => r.stringIndex == 2), isTrue);
      expect(settled.map((r) => r.noteName).toSet().length, 1);
    });

    test('noisy room: the string and cents stay put', () {
      const rate = 44100;
      final rng = math.Random(9);
      final clean = tone(110, rate, 2, centsOff: -10);
      final noisy = Float32List.fromList(<double>[
        for (final v in clean) v + (rng.nextDouble() - 0.5) * 0.02,
      ]);
      final readings = run(
        TunerEngine(),
        noisy,
        rate,
      ).whereType<TunerReading>().toList();
      // While the string is still well above the noise floor (the last
      // third, where it has decayed to about the noise level, is left out).
      final settled = readings
          .skip(readings.length ~/ 3)
          .take(readings.length ~/ 3);
      expect(settled.every((r) => r.stringIndex == 1), isTrue);
      expect(settled.every((r) => (r.cents + 10).abs() < 3.5), isTrue);
    });

    test(
      'keeps the last reading briefly after the sound dies, then clears',
      () {
        const rate = 44100;
        final engine = TunerEngine();
        run(engine, tone(110, rate, 0.6), rate);
        final held = run(engine, Float32List(rate ~/ 2), rate).last;
        expect(held, isNotNull);
        expect(held!.holding, isTrue);
        final gone = run(engine, Float32List(rate * 2), rate).last;
        expect(gone, isNull);
      },
    );

    test('changing string: a new pitch takes over without gliding through', () {
      const rate = 44100;
      final engine = TunerEngine();
      run(engine, tone(82.41, rate, 0.8), rate);
      final r = run(engine, tone(110, rate, 0.8), rate).last!;
      expect(r.stringIndex, 1);
      expect(r.cents.abs(), lessThan(3));
    });

    test('locking a string measures against it, whatever is played', () {
      final e = TunerEngine()..lockedString = 3; // G3
      final r = run(e, tone(220, 44100, 1), 44100).last!; // A3
      expect(r.stringIndex, 3);
      expect(r.cents, closeTo(200, 6));
    });

    test('a plucked Karplus-Strong string is read correctly too', () {
      final pluck = KarplusStrong.pluck(hz: 164.81, seconds: 1.5, decaySec: 2);
      final e = TunerEngine(tuning: null);
      final r = run(e, pluck, 44100).whereType<TunerReading>().last;
      expect(r.noteName, 'E');
      expect(r.cents.abs(), lessThan(4));
    });
  });
}
