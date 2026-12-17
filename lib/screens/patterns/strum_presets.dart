import '../../models/strumming_pattern.dart';

/// A strumming pattern to learn, with its names in both languages.
class StrumPreset {
  const StrumPreset(
    this.id,
    this.nameEn,
    this.nameHi,
    this.notation,
    this.level, {
    this.beatsPerBar = 4,
  });

  final String id;
  final String nameEn;
  final String nameHi;

  /// One token per eighth note: `D` down, `U` up, `X` mute, `-` rest.
  final String notation;

  /// 1 easy, 2 medium, 3 harder.
  final int level;
  final int beatsPerBar;

  String name(bool hindi) => hindi ? nameHi : nameEn;

  StrummingPattern get pattern =>
      StrummingPattern.parse(notation, beatsPerBar: beatsPerBar);
}

class StrumPresets {
  const StrumPresets._();

  static const List<StrumPreset> all = <StrumPreset>[
    StrumPreset('quarters', 'Four downs', 'चार डाउन', 'D - D - D - D -', 1),
    StrumPreset(
      'eighths',
      'Down-up, all the way',
      'डाउन-अप लगातार',
      'D U D U D U D U',
      1,
    ),
    StrumPreset(
      'folk',
      'Campfire (D DU UDU)',
      'कैम्पफ़ायर (D DU UDU)',
      'D - D U - U D U',
      2,
    ),
    StrumPreset('pop', 'Pop ballad', 'पॉप बैलेड', 'D - - U - U D U', 2),
    StrumPreset('rock', 'Rock drive', 'रॉक ड्राइव', 'D - D - D U D U', 2),
    StrumPreset(
      'reggae',
      'Reggae offbeat',
      'रेगे ऑफ़बीट',
      '- U - U - U - U',
      2,
    ),
    StrumPreset('country', 'Boom-chuck', 'बूम-चक', 'D - X - D - X -', 2),
    StrumPreset('funk', 'Funk chop', 'फ़ंक चॉप', 'X - X U - U X U', 3),
    StrumPreset(
      'bollywood',
      'Bollywood strum',
      'बॉलीवुड स्ट्रम',
      'D - D U D U D U',
      3,
    ),
    StrumPreset(
      'waltz',
      'Waltz (3/4)',
      'वाल्ट्ज़ (3/4)',
      'D - D U D U',
      1,
      beatsPerBar: 3,
    ),
    StrumPreset(
      'waltz2',
      'Folk waltz (3/4)',
      'फ़ोक वाल्ट्ज़ (3/4)',
      'D - - U D U',
      2,
      beatsPerBar: 3,
    ),
  ];

  static StrumPreset byId(String id) =>
      all.firstWhere((p) => p.id == id, orElse: () => all.first);
}

/// Chord sequences worth practising a pattern over.
class ProgressionPreset {
  const ProgressionPreset(this.nameEn, this.nameHi, this.chords);

  final String nameEn;
  final String nameHi;
  final List<String> chords;

  String name(bool hindi) => hindi ? nameHi : nameEn;
}

class Progressions {
  const Progressions._();

  static const List<ProgressionPreset> all = <ProgressionPreset>[
    ProgressionPreset('G C D Em', 'G C D Em', <String>['G', 'C', 'D', 'Em']),
    ProgressionPreset('C G Am F', 'C G Am F', <String>['C', 'G', 'Am', 'F']),
    ProgressionPreset('Am F C G', 'Am F C G', <String>['Am', 'F', 'C', 'G']),
    ProgressionPreset('D A Bm G', 'D A Bm G', <String>['D', 'A', 'Bm', 'G']),
    ProgressionPreset('Em C G D', 'Em C G D', <String>['Em', 'C', 'G', 'D']),
    ProgressionPreset('A D E', 'A D E', <String>['A', 'D', 'E', 'D']),
    ProgressionPreset('Am G F E', 'Am G F E', <String>['Am', 'G', 'F', 'E']),
  ];
}
