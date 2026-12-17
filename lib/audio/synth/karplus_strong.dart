import 'dart:math' as math;
import 'dart:typed_data';

/// A deterministic noise source so the same string always sounds the same
/// (and tests can compare renders).
class Noise {
  Noise(int seed) : _state = (seed * 2654435761) % 4294967296;

  int _state;

  /// Uniform in [-1, 1). A linear congruential generator whose products stay
  /// below 2^53, so it gives the same numbers on the VM and in JavaScript.
  double next() {
    _state = (_state * 1664525 + 1013904223) % 4294967296;
    return _state / 2147483648.0 - 1.0;
  }
}

/// A plucked string by Karplus-Strong synthesis.
///
/// A burst of noise circulates in a delay line the length of one period. Each
/// pass it is averaged with its neighbour (a gentle low-pass, so high
/// harmonics die first as on a real string) and scaled by a loss factor. The
/// delay is not a whole number of samples, so a first-order all-pass supplies
/// the fractional part; that keeps the pitch within about a cent instead of
/// being rounded to the nearest sample period.
class KarplusStrong {
  const KarplusStrong._();

  static const int sampleRate = 44100;

  /// Renders [seconds] of a string at [hz].
  ///
  /// * [decaySec]: time for the string to fall 60 dB.
  /// * [brightness]: 0 (dull, as if plucked with the pad of the finger) to 1.
  /// * [pluckPosition]: where along the string it is plucked (0.1 near the
  ///   bridge, 0.5 in the middle); it combs out harmonics as a real pluck does.
  static Float32List pluck({
    required double hz,
    required double seconds,
    int rate = sampleRate,
    double decaySec = 3,
    double brightness = 0.6,
    double pluckPosition = 0.17,
    int seed = 1,
    double amplitude = 1,
  }) {
    final total = (seconds * rate).round();
    final out = Float32List(total);
    final period = rate / hz;
    // Loop delay = N + 0.5 (averaging filter) + d (all-pass); keep d in
    // [0.5, 1.5) where the first-order all-pass is most accurate.
    final n = math.max(2, (period - 1.0).floor());
    final d = period - 0.5 - n;
    final a = (1 - d) / (1 + d);
    final loss = math.pow(0.001, 1 / (decaySec * hz)).toDouble();

    final ring = Float64List(n);
    final noise = Noise(seed);
    var lp = 0.0;
    final cutoff = 0.15 + 0.85 * brightness.clamp(0.0, 1.0);
    for (var i = 0; i < n; i++) {
      lp += cutoff * (noise.next() - lp);
      ring[i] = lp;
    }
    final comb = math.max(1, (pluckPosition * n).round());
    final shaped = Float64List(n);
    for (var i = 0; i < n; i++) {
      shaped[i] = ring[i] - ring[(i - comb + n) % n];
    }
    var mean = 0.0;
    for (final v in shaped) {
      mean += v;
    }
    mean /= n;
    var energy = 0.0;
    for (var i = 0; i < n; i++) {
      shaped[i] -= mean;
      energy += shaped[i] * shaped[i];
    }
    final scale = energy == 0 ? 0.0 : amplitude * 0.5 / math.sqrt(energy / n);
    for (var i = 0; i < n; i++) {
      ring[i] = shaped[i] * scale;
    }

    var idx = 0;
    var prev = ring[n - 1];
    var apX = 0.0;
    var apY = 0.0;
    for (var i = 0; i < total; i++) {
      final delayed = ring[idx];
      out[i] = delayed;
      final filtered = loss * 0.5 * (delayed + prev);
      prev = delayed;
      final y = a * filtered + apX - a * apY;
      apX = filtered;
      apY = y;
      ring[idx] = y;
      if (++idx == n) idx = 0;
    }
    return out;
  }
}
