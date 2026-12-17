import 'dart:math' as math;

/// Western note names for the twelve pitch classes (0 = C).
///
/// A pitch class is a note without an octave: C is 0, C sharp is 1 and so on
/// up to B at 11. Every function in `lib/music/` works in pitch classes and
/// semitone intervals so Western and Indian naming can share one model.
class Pitch {
  const Pitch._();

  static const List<String> sharpNames = <String>[
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
  ];

  static const List<String> flatNames = <String>[
    'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B', //
  ];

  /// Wraps any integer into 0..11.
  static int wrap(int value) => ((value % 12) + 12) % 12;

  /// The name of [pitchClass]. Sharps by default; [flats] for keys like Eb.
  static String name(int pitchClass, {bool flats = false}) {
    final pc = wrap(pitchClass);
    return flats ? flatNames[pc] : sharpNames[pc];
  }

  /// Parses `C`, `c#`, `Db`, `Bb`. Returns null for anything else.
  static int? parse(String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    final head = t[0].toUpperCase();
    const natural = <String, int>{
      'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11, //
    };
    final base = natural[head];
    if (base == null) return null;
    var shift = 0;
    for (final ch in t.substring(1).split('')) {
      if (ch == '#' || ch == '♯') {
        shift++;
      } else if (ch == 'b' || ch == '♭') {
        shift--;
      } else {
        return null;
      }
    }
    return wrap(base + shift);
  }

  /// MIDI note number for [pitchClass] in [octave] (C4 = 60, A4 = 69).
  static int midi(int pitchClass, int octave) =>
      12 * (octave + 1) + wrap(pitchClass);

  /// Frequency of a MIDI note against an A4 reference (440 Hz by default).
  static double hzOfMidi(int midi, {double a4 = 440}) =>
      a4 * math.pow(2, (midi - 69) / 12).toDouble();
}
