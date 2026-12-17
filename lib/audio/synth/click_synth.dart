import 'dart:math' as math;
import 'dart:typed_data';

import '../music/rhythm.dart';
import 'karplus_strong.dart';

/// The metronome voices: short, dry, wooden clicks, each at its own pitch so
/// the accent pattern of a taal is heard and not only seen.
class ClickSynth {
  const ClickSynth._();

  static const Map<String, (double, double, double)> _voices =
      <String, (double, double, double)>{
        // id: (frequency Hz, decay seconds, level)
        RhythmBuilder.clickSam: (1900, 0.011, 0.95),
        RhythmBuilder.clickTaali: (1500, 0.010, 0.85),
        RhythmBuilder.clickNormal: (1000, 0.008, 0.75),
        RhythmBuilder.clickKhali: (640, 0.006, 0.6),
        RhythmBuilder.clickSub: (1150, 0.004, 0.45),
      };

  static Iterable<String> get ids => _voices.keys;

  static Float32List render(String id, {int rate = KarplusStrong.sampleRate}) {
    final (hz, decay, level) = _voices[id]!;
    final n = (rate * 0.06).round();
    final out = Float32List(n);
    final noise = Noise(7);
    for (var i = 0; i < n; i++) {
      final t = i / rate;
      final env = math.exp(-t / decay) * math.min(1.0, t / 0.0004);
      final tone =
          math.sin(2 * math.pi * hz * t) +
          0.45 * math.sin(2 * math.pi * hz * 2.41 * t);
      out[i] = (level * env * (0.7 * tone + 0.12 * noise.next())).toDouble();
    }
    return out;
  }
}
