import 'dart:math' as math;

/// Pitch arithmetic shared by every practice tool.
class PitchMath {
  const PitchMath._();

  static const List<String> sharpNames = <String>[
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
  ];

  /// Concert pitch of A4 in Hz. Calibration in the tuner changes it.
  static const double a4 = 440;

  static double midiToHz(num midi, {double reference = a4}) =>
      reference * math.pow(2, (midi - 69) / 12).toDouble();

  static double hzToMidi(double hz, {double reference = a4}) =>
      69 + 12 * math.log(hz / reference) / math.ln2;

  /// Signed cents from [referenceHz] to [hz].
  static double cents(double hz, double referenceHz) =>
      1200 * math.log(hz / referenceHz) / math.ln2;

  static int pitchClass(num midi) => ((midi.round() % 12) + 12) % 12;

  static String noteName(int midi) => sharpNames[pitchClass(midi)];

  /// `E2`, `C#4` ... (scientific pitch notation, MIDI 60 = C4).
  static String noteWithOctave(int midi) =>
      '${noteName(midi)}${midi ~/ 12 - 1}';

  /// Parses `E2`, `C#3`, `Bb1`; returns null when it is not a note.
  static int? parseNote(String text) {
    final m = RegExp(r'^([A-Ga-g])([#b]?)(-?\d)$').firstMatch(text.trim());
    if (m == null) return null;
    const base = <String, int>{
      'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11, //
    };
    var pc = base[m.group(1)!.toUpperCase()]!;
    if (m.group(2) == '#') pc++;
    if (m.group(2) == 'b') pc--;
    return (int.parse(m.group(3)!) + 1) * 12 + pc;
  }
}
