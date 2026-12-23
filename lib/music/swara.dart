import 'pitch.dart';

/// The twelve swarasthanas of Indian music, as semitones above Sa.
///
/// Sa and Pa are *achal* (fixed): they have one form. Re, Ga, Dha and Ni each
/// have a *komal* (flat) and *shuddha* (natural) form, and Ma has a shuddha
/// and a *tivra* (sharp) form.
enum Swara {
  sa(0, 'Sa', 'सा', achal: true),
  reKomal(1, 're', 'रे॒'),
  re(2, 'Re', 'रे'),
  gaKomal(3, 'ga', 'ग॒'),
  ga(4, 'Ga', 'ग'),
  ma(5, 'Ma', 'म'),
  maTivra(6, "Ma'", 'म॑'),
  pa(7, 'Pa', 'प', achal: true),
  dhaKomal(8, 'dha', 'ध॒'),
  dha(9, 'Dha', 'ध'),
  niKomal(10, 'ni', 'नि॒'),
  ni(11, 'Ni', 'नि');

  const Swara(this.semitone, this.roman, this.devanagari, {this.achal = false});

  /// Distance above Sa in semitones, 0..11.
  final int semitone;

  /// Roman spelling. Lower case marks komal, an apostrophe marks tivra Ma.
  final String roman;

  /// Devanagari spelling with the komal (॒) and tivra (॑) marks.
  final String devanagari;

  /// True for Sa and Pa, which have no komal or tivra form.
  final bool achal;

  bool get isKomal =>
      this == reKomal || this == gaKomal || this == dhaKomal || this == niKomal;

  bool get isTivra => this == maTivra;

  /// The swara [semitones] above Sa (wraps around the octave).
  static Swara fromSemitone(int semitones) => values[Pitch.wrap(semitones)];

  /// Roman or Devanagari spelling.
  String label({bool devanagariScript = false}) =>
      devanagariScript ? devanagari : roman;
}
