import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sursaar/audio/music/pitch_math.dart';
import 'package:sursaar/audio/synth/click_synth.dart';
import 'package:sursaar/audio/synth/karplus_strong.dart';
import 'package:sursaar/audio/synth/strum_synth.dart';
import 'package:sursaar/audio/synth/tanpura.dart';
import 'package:sursaar/audio/synth/wav.dart';
import 'package:sursaar/teacher/analysis/pitch_detector.dart';

/// Energy of [x] at [hz] (Goertzel).
double energyAt(Float32List x, double hz, int rate) {
  final w = 2 * math.pi * hz / rate;
  var re = 0.0, im = 0.0;
  for (var i = 0; i < x.length; i++) {
    re += x[i] * math.cos(w * i);
    im += x[i] * math.sin(w * i);
  }
  return (re * re + im * im) / x.length;
}

void main() {
  const rate = KarplusStrong.sampleRate;

  group('Karplus-Strong pluck', () {
    final detector = PitchDetector(sampleRate: rate, minHz: 60, maxHz: 1500);
    for (final midi in <int>[40, 45, 50, 55, 59, 64, 69, 76]) {
      final hz = PitchMath.midiToHz(midi);
      test(
        '${PitchMath.noteWithOctave(midi)} is in tune with the detector',
        () {
          final pluck = KarplusStrong.pluck(hz: hz, seconds: 1.0, decaySec: 2);
          // Measure a stretch after the noisy attack has settled.
          final window = pluck.sublist(rate ~/ 5);
          final est = detector.estimate(window);
          expect(est, isNotNull);
          expect(
            PitchMath.cents(est!.frequency, hz).abs(),
            lessThan(4),
            reason: '${est.frequency} Hz vs $hz Hz',
          );
        },
      );
    }

    test('it decays and never blows up', () {
      final p = KarplusStrong.pluck(hz: 110, seconds: 4, decaySec: 3);
      double rms(int from, int to) {
        var s = 0.0;
        for (var i = from; i < to; i++) {
          s += p[i] * p[i];
        }
        return math.sqrt(s / (to - from));
      }

      expect(p.every((v) => v.isFinite && v.abs() <= 1.5), isTrue);
      expect(rms(rate * 3, rate * 4), lessThan(rms(0, rate) * 0.5));
    });

    test('same seed, same sound; different seed differs', () {
      final a = KarplusStrong.pluck(hz: 220, seconds: .1, seed: 3);
      final b = KarplusStrong.pluck(hz: 220, seconds: .1, seed: 3);
      final c = KarplusStrong.pluck(hz: 220, seconds: .1, seed: 4);
      expect(a, orderedEquals(b));
      expect(a, isNot(orderedEquals(c)));
    });
  });

  group('tanpura', () {
    test('every string is at the right pitch for Sa = D3 (146.83 Hz)', () {
      final sa = PitchMath.midiToHz(50);
      final loop = TanpuraSynth.renderLoop(TanpuraSpec(saHz: sa));
      for (final f in <double>[sa * 0.75, sa, sa / 2]) {
        final right = energyAt(loop, f, rate);
        final sharp = energyAt(loop, f * math.pow(2, 60 / 1200), rate);
        final flat = energyAt(loop, f * math.pow(2, -60 / 1200), rate);
        expect(right, greaterThan(sharp * 4), reason: '$f Hz vs +60c');
        expect(right, greaterThan(flat * 4), reason: '$f Hz vs -60c');
      }
    });

    test('Ma and Ni tunings move the side string', () {
      final sa = PitchMath.midiToHz(50);
      final ma = TanpuraSynth.renderLoop(
        TanpuraSpec(saHz: sa, side: SideString.ma),
      );
      final ni = TanpuraSynth.renderLoop(
        TanpuraSpec(saHz: sa, side: SideString.ni),
      );
      final pa = TanpuraSynth.renderLoop(TanpuraSpec(saHz: sa));
      double ratio(Float32List x, double f) =>
          energyAt(x, f, rate) / energyAt(x, f * math.pow(2, 70 / 1200), rate);
      expect(ratio(ma, sa * 2 / 3), greaterThan(4));
      expect(ratio(ni, sa * 15 / 16), greaterThan(4));
      expect(ratio(pa, sa * 2 / 3), lessThan(2)); // not there with Pa tuning
    });

    test('Sa between semitones: 138 Hz is not rounded to a note', () {
      const sa = 138.0;
      final loop = TanpuraSynth.renderLoop(const TanpuraSpec(saHz: sa));
      final right = energyAt(loop, sa, rate);
      final roundedNote = energyAt(
        loop,
        PitchMath.midiToHz(49),
        rate,
      ); // C#3 138.59
      expect(right, greaterThan(roundedNote * 3));
    });

    test('the loop is seamless: no jump across the seam, no silent gap', () {
      for (final cycle in <double>[3.0, 5.6, 9.0]) {
        final loop = TanpuraSynth.renderLoop(
          TanpuraSpec(saHz: 146.83, cycleSec: cycle),
        );
        expect(loop.length, (cycle * rate).round());
        expect(loop.every((v) => v.isFinite && v.abs() <= 0.86), isTrue);
        // Largest sample-to-sample step inside the loop vs across the seam.
        var maxStep = 0.0;
        for (var i = 1; i < loop.length; i++) {
          maxStep = math.max(maxStep, (loop[i] - loop[i - 1]).abs());
        }
        final seam = (loop.first - loop.last).abs();
        expect(seam, lessThan(maxStep), reason: 'seam step at cycle $cycle');
        // Loudness never drops to nothing anywhere (a gap would be a click
        // in the loop's rhythm).
        final block = rate ~/ 4;
        for (var s = 0; s + block <= loop.length; s += block) {
          var e = 0.0;
          for (var i = s; i < s + block; i++) {
            e += loop[i] * loop[i];
          }
          expect(math.sqrt(e / block), greaterThan(0.005), reason: 'gap at $s');
        }
      }
    });

    test('jawari adds upper harmonics', () {
      const sa = 146.83;
      double highShare(double jawari) {
        final loop = TanpuraSynth.renderLoop(
          const TanpuraSpec(saHz: sa).copyWithJawari(jawari),
        );
        var low = 0.0, high = 0.0;
        for (var h = 1; h <= 20; h++) {
          final e = energyAt(loop, sa * h, rate);
          h <= 4 ? low += e : high += e;
        }
        return high / low;
      }

      expect(highShare(0.9), greaterThan(highShare(0.0) * 1.5));
    });

    test('speed changes the loop length', () {
      expect(const TanpuraSpec(saHz: 100, cycleSec: 2.8).cycleSec * 2, 5.6);
    });
  });

  group('clicks and strums', () {
    test('every click is short, finite and starts at zero', () {
      for (final id in ClickSynth.ids) {
        final c = ClickSynth.render(id);
        expect(c.length, lessThan(rate * 0.1));
        expect(c.first, 0);
        expect(c.every((v) => v.isFinite && v.abs() <= 1), isTrue, reason: id);
      }
    });

    test('a G chord strum contains its notes', () {
      final synth = StrumSynth();
      final g = synth.strum(<int>[43, 47, 50, 55, 59, 67], down: true);
      expect(g.every((v) => v.abs() <= 0.91), isTrue);
      final e = energyAt(g, PitchMath.midiToHz(43), rate);
      final off = energyAt(g, PitchMath.midiToHz(43) * math.pow(2, 0.4), rate);
      expect(e, greaterThan(off * 3));
    });

    test('a downstroke is louder and longer than an upstroke', () {
      final synth = StrumSynth();
      final notes = <int>[48, 52, 55, 60, 64];
      final d = synth.strum(notes, down: true);
      final u = synth.strum(notes, down: false);
      double rms(Float32List x) =>
          math.sqrt(x.fold<double>(0, (s, v) => s + v * v) / x.length);
      expect(d.length, greaterThan(u.length));
      expect(rms(d), greaterThan(rms(u)));
    });

    test('WAV header is valid', () {
      final wav = Wav.encode(
        Float32List.fromList(<double>[0, 0.5, -0.5]),
        44100,
      );
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
      expect(wav.length, 44 + 6);
      final data = ByteData.sublistView(wav);
      expect(data.getUint32(24, Endian.little), 44100);
      expect(data.getInt16(46, Endian.little), closeTo(16384, 1));
    });
  });
}

extension on TanpuraSpec {
  TanpuraSpec copyWithJawari(double j) =>
      TanpuraSpec(saHz: saHz, side: side, cycleSec: cycleSec, jawari: j);
}
