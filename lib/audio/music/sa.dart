import '../../music/music_context.dart';
import '../../music/pitch.dart';
import '../../music/scales.dart';
import '../../music/swara.dart';
import 'pitch_math.dart';

/// Sa as a continuous pitch.
///
/// The app-wide setting (`SaSetting`) is a whole note, but a singer's Sa often
/// sits between two: 138 Hz is neither C#3 nor C3. [midi] may therefore be
/// fractional (60.25 = C4 plus 25 cents), which the tanpura honours exactly.
class SaPitch {
  const SaPitch(this.midi);

  /// A semitone Sa with optional fine tuning.
  factory SaPitch.fromNote(int midi, {double cents = 0}) =>
      SaPitch(midi + cents / 100);

  static const SaPitch defaultSa = SaPitch(48); // C3, a comfortable male Sa

  final double midi;

  /// Sa in Hz against [a4].
  double hzAt({double a4 = PitchMath.a4}) =>
      PitchMath.midiToHz(midi, reference: a4);

  double get hz => hzAt();

  /// The nearest equal-tempered note.
  int get nearestMidi => midi.round();

  int get pitchClass => PitchMath.pitchClass(midi);

  /// How far Sa is from [nearestMidi], in cents (-50..+50).
  double get centsOffNearest => (midi - nearestMidi) * 100;

  String get noteName => PitchMath.noteWithOctave(nearestMidi);

  @override
  bool operator ==(Object other) => other is SaPitch && other.midi == midi;

  @override
  int get hashCode => midi.hashCode;
}

/// Names a sounding note against Sa, in either vocabulary.
class NoteLabels {
  const NoteLabels._();

  /// Semitones above Sa for [midi] (0..11).
  static int degreeOf(int midi, SaPitch sa) =>
      Pitch.wrap(midi - sa.nearestMidi);

  static Swara swaraOf(int midi, SaPitch sa) =>
      Swara.fromSemitone(degreeOf(midi, sa));

  /// What to print for [midi]: the swara name when [system] is classical,
  /// otherwise the Western note name.
  static String label(
    int midi,
    SaPitch sa,
    MusicSystem system, {
    bool hindi = false,
  }) => system == MusicSystem.classical
      ? swaraOf(midi, sa).label(devanagariScript: hindi)
      : PitchMath.noteName(midi);

  /// The other vocabulary, for a smaller second line.
  static String otherLabel(
    int midi,
    SaPitch sa,
    MusicSystem system, {
    bool hindi = false,
  }) => label(
    midi,
    sa,
    system == MusicSystem.classical
        ? MusicSystem.western
        : MusicSystem.classical,
    hindi: hindi,
  );
}

/// Every scale the practice screens offer: Western modes and thaats.
class ScaleCatalog {
  const ScaleCatalog._();

  static final List<ScaleDef> all = <ScaleDef>[
    ...WesternScales.all,
    ...Thaats.all,
  ];

  static ScaleDef byId(String id) =>
      all.firstWhere((s) => s.id == id, orElse: () => WesternScales.major);

  /// Scales in the order the current system prefers.
  static List<ScaleDef> ordered(MusicSystem system) =>
      system == MusicSystem.classical
      ? <ScaleDef>[...Thaats.all, ...WesternScales.all]
      : all;
}
