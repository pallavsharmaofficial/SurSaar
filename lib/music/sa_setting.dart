import 'package:equatable/equatable.dart';

import 'pitch.dart';
import 'swara.dart';

/// Where the singer's Sa sits.
///
/// In Indian music Sa is not a fixed pitch: it is wherever this voice (or this
/// tanpura) is comfortable. Every other swara is measured from it. [pitchClass]
/// is 0..11 (C = 0) and [octave] places Sa in absolute pitch so a tanpura can
/// be tuned to it. Octave 3 puts C at about 131 Hz, a comfortable male Sa;
/// octave 4 suits many female voices.
class SaSetting extends Equatable {
  const SaSetting({this.pitchClass = 0, this.octave = defaultOctave})
    : assert(pitchClass >= 0 && pitchClass < 12);

  /// Sa is C in the third octave until the singer says otherwise.
  static const SaSetting standard = SaSetting();
  static const int defaultOctave = 3;
  static const int minOctave = 2;
  static const int maxOctave = 5;

  final int pitchClass;
  final int octave;

  /// Western name of Sa, e.g. `D` or `C#`.
  String get westernName => Pitch.name(pitchClass);

  /// Name with flats where the usual key would use them (`Bb`, `Eb`).
  String get westernNameForKey => Pitch.name(
    pitchClass,
    flats: const <int>{1, 3, 5, 8, 10}.contains(pitchClass),
  );

  int get midi => Pitch.midi(pitchClass, octave);

  /// Sa in Hz against the given A4 reference.
  double hz({double a4 = 440}) => Pitch.hzOfMidi(midi, a4: a4);

  /// The swara that the Western pitch class [pc] plays when this is Sa.
  Swara swaraOf(int pc) => Swara.fromSemitone(pc - pitchClass);

  /// The Western pitch class (0..11) of [swara] when this is Sa.
  int pitchClassOf(Swara swara) => Pitch.wrap(pitchClass + swara.semitone);

  /// Moves Sa by [semitones], wrapping the pitch class and carrying the
  /// octave so the sounding pitch moves by exactly that much.
  SaSetting shifted(int semitones) {
    final total = midi + semitones;
    final oct = (total ~/ 12) - 1;
    return SaSetting(
      pitchClass: Pitch.wrap(total),
      octave: oct.clamp(minOctave, maxOctave),
    );
  }

  SaSetting copyWith({int? pitchClass, int? octave}) => SaSetting(
    pitchClass: pitchClass ?? this.pitchClass,
    octave: octave ?? this.octave,
  );

  @override
  List<Object?> get props => <Object?>[pitchClass, octave];
}
