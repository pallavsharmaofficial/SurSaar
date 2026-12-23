import 'dart:math' as math;
import 'dart:typed_data';

import 'karplus_strong.dart';

/// What the first (side) string of a tanpura is tuned to.
enum SideString {
  /// Pancham: the usual tuning.
  pa(3 / 2),

  /// Madhyam: for ragas without Pa.
  ma(4 / 3),

  /// Nishad: for ragas that leave out Pa and Ma.
  ni(15 / 8);

  const SideString(this.ratio);

  /// Just-intonation ratio above Sa. The string sounds an octave lower.
  final double ratio;
}

class TanpuraSpec {
  const TanpuraSpec({
    required this.saHz,
    this.side = SideString.pa,
    this.cycleSec = 5.6,
    this.jawari = 0.6,
    this.sampleRate = KarplusStrong.sampleRate,
  });

  /// The pitch called Sa, in Hz. Any value: singers sit between semitones.
  final double saHz;
  final SideString side;

  /// One full round of four plucks, in seconds. Shorter is faster.
  final double cycleSec;

  /// 0 = a clean pluck, 1 = a pronounced buzz.
  final double jawari;
  final int sampleRate;

  /// Frequencies of the four strings in plucking order: side string, two Sa
  /// strings, bass Sa.
  List<double> get stringHz => <double>[
    saHz * side.ratio / 2,
    saHz,
    saHz,
    saHz / 2,
  ];

  /// When each pluck lands, as a fraction of the cycle.
  static const List<double> pluckAt = <double>[0.02, 0.27, 0.49, 0.74];
}

/// Renders one seamless loop of a tanpura.
///
/// Four strings are plucked in turn. Each string rings for longer than the
/// gap before it is plucked again, so its tail is wrapped around the end of
/// the buffer and added to the start. The loop therefore has no seam: the
/// last sample is followed by the first as if the strings had never stopped.
class TanpuraSynth {
  const TanpuraSynth._();

  /// The whole loop, rendered in one go (tests, tools).
  static Float32List renderLoop(TanpuraSpec spec) {
    final length = (spec.cycleSec * spec.sampleRate).round();
    final mix = Float64List(length);
    for (var s = 0; s < 4; s++) {
      addString(mix, spec, s);
    }
    return finish(mix);
  }

  /// The same loop, handing control back to the event loop between strings
  /// so a UI frame can run: about 0.1 s of work on a phone, split in four.
  static Future<Float32List> renderLoopAsync(TanpuraSpec spec) async {
    final length = (spec.cycleSec * spec.sampleRate).round();
    final mix = Float64List(length);
    for (var s = 0; s < 4; s++) {
      addString(mix, spec, s);
      await Future<void>.delayed(Duration.zero);
    }
    return finish(mix);
  }

  /// Adds string [s] (0..3) into [mix], wrapping its tail round the end.
  static void addString(Float64List mix, TanpuraSpec spec, int s) {
    final rate = spec.sampleRate;
    final length = mix.length;
    const decays = <double>[5.5, 7.0, 7.0, 8.0];
    const gains = <double>[0.75, 0.9, 0.9, 1.0];
    // The two Sa strings are never exactly in unison; a cent or two apart
    // gives the slow shimmer a real tanpura has.
    final detune = s == 1
        ? 0.9
        : s == 2
        ? -0.9
        : 0.0;
    final f = spec.stringHz[s] * math.pow(2, detune / 1200);
    final dry = KarplusStrong.pluck(
      hz: f.toDouble(),
      seconds: decays[s] + 1.0,
      rate: rate,
      decaySec: decays[s],
      brightness: 0.55,
      pluckPosition: 0.13,
      seed: 11 + s * 7,
    );
    final voiced = _jawari(dry, rate, spec.jawari);
    final start = (TanpuraSpec.pluckAt[s] * length).round();
    for (var i = 0; i < voiced.length; i++) {
      mix[(start + i) % length] += voiced[i] * gains[s];
    }
  }

  static Float32List finish(Float64List mix) {
    var peak = 0.0;
    for (final v in mix) {
      peak = math.max(peak, v.abs());
    }
    final out = Float32List(mix.length);
    final norm = peak == 0 ? 0.0 : 0.85 / peak;
    for (var i = 0; i < mix.length; i++) {
      out[i] = mix[i] * norm;
    }
    return out;
  }

  /// The jawari: the bridge of a tanpura is curved so the string grazes it,
  /// which makes the upper harmonics swell as the note decays, giving the
  /// buzzing, "singing" tone. Here a soft-clipped copy of the upper band is
  /// added with a drive that grows over the first second.
  static Float64List _jawari(Float32List dry, int rate, double amount) {
    final out = Float64List(dry.length);
    final a = amount.clamp(0.0, 1.0);
    var lp = 0.0;
    for (var i = 0; i < dry.length; i++) {
      final x = dry[i].toDouble();
      lp += 0.1 * (x - lp);
      final hp = x - lp;
      final t = i / rate;
      final drive = 1 + 14 * a * (1 - math.exp(-t / 0.8));
      final buzz = _tanh(drive * hp * 6) / 6;
      out[i] = x + a * 1.6 * buzz;
    }
    return out;
  }

  static double _tanh(double x) {
    if (x > 9) return 1;
    if (x < -9) return -1;
    final e = math.exp(2 * x);
    return (e - 1) / (e + 1);
  }
}
