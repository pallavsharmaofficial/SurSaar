import '../../audio/music/pitch_math.dart';

/// A set of open strings, low to high.
class Tuning {
  const Tuning(this.id, this.nameEn, this.nameHi, this.midi);

  final String id;
  final String nameEn;
  final String nameHi;

  /// MIDI numbers, string 6 (lowest) first.
  final List<int> midi;

  String name(bool hindi) => hindi ? nameHi : nameEn;

  /// `E A D G B E`
  List<String> get noteNames => <String>[
    for (final m in midi) PitchMath.noteName(m),
  ];

  /// What a string button says: `Low E`, `A` ... `High e` in standard tuning,
  /// where those names are what a beginner has been taught; note names
  /// otherwise.
  List<String> get stringLabels => id == 'standard'
      ? const <String>['Low E', 'A', 'D', 'G', 'B', 'High e']
      : noteNames;

  /// `E2`, `A2` ...
  List<String> get fullNames => <String>[
    for (final m in midi) PitchMath.noteWithOctave(m),
  ];

  double hzOf(int string, {double a4 = PitchMath.a4}) =>
      PitchMath.midiToHz(midi[string], reference: a4);
}

class Tunings {
  const Tunings._();

  static const Tuning standard = Tuning(
    'standard',
    'Standard (E A D G B E)',
    'स्टैंडर्ड (E A D G B E)',
    <int>[40, 45, 50, 55, 59, 64],
  );
  static const Tuning dropD = Tuning('drop_d', 'Drop D', 'ड्रॉप D', <int>[
    38,
    45,
    50,
    55,
    59,
    64,
  ]);
  static const Tuning openG = Tuning(
    'open_g',
    'Open G (D G D G B D)',
    'ओपन G (D G D G B D)',
    <int>[38, 43, 50, 55, 59, 62],
  );
  static const Tuning openD = Tuning(
    'open_d',
    'Open D (D A D F# A D)',
    'ओपन D (D A D F# A D)',
    <int>[38, 45, 50, 54, 57, 62],
  );
  static const Tuning dadgad = Tuning('dadgad', 'DADGAD', 'DADGAD', <int>[
    38,
    45,
    50,
    55,
    57,
    62,
  ]);
  static const Tuning halfStepDown = Tuning(
    'half_down',
    'Half step down (Eb)',
    'आधा सुर नीचे (Eb)',
    <int>[39, 44, 49, 54, 58, 63],
  );
  static const Tuning fullStepDown = Tuning(
    'full_down',
    'Whole step down (D)',
    'एक सुर नीचे (D)',
    <int>[38, 43, 48, 53, 57, 62],
  );

  static const List<Tuning> all = <Tuning>[
    standard, dropD, halfStepDown, fullStepDown, openG, openD, dadgad, //
  ];

  static Tuning byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => standard);
}
