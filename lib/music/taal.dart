import 'package:equatable/equatable.dart';

/// How a beat is stressed inside a cycle.
enum BeatAccent {
  /// Beat 1 of a Western bar, or *sam* of a taal: the strongest beat.
  strong,

  /// The start of a group: a Western secondary stress, or a *tali* clap.
  medium,

  /// A *khali* (wave, empty) beat: played softer, and shown as 0.
  soft,

  /// Any other beat.
  normal,
}

/// Where a beat falls in a cycle.
class CyclePosition extends Equatable {
  const CyclePosition({
    required this.beat,
    required this.group,
    required this.beatInGroup,
  });

  /// Zero based beat in the cycle.
  final int beat;

  /// Zero based vibhag (taal) or beat group (Western).
  final int group;

  /// Zero based beat inside its group.
  final int beatInGroup;

  @override
  List<Object?> get props => <Object?>[beat, group, beatInGroup];
}

/// A repeating rhythmic cycle: a Western time signature or an Indian taal.
class RhythmCycle extends Equatable {
  const RhythmCycle({
    required this.id,
    required this.nameEn,
    required this.nameHi,
    required this.groups,
    required this.markers,
    this.classical = false,
    this.bols = const <String>[],
    this.unitEn = 'beat',
    this.unitHi = 'बीट',
  });

  final String id;
  final String nameEn;
  final String nameHi;

  /// Beats in each group, in order. A taal's vibhags, or a bar's beat groups.
  final List<int> groups;

  /// One marker per group. For a taal: `X` (sam), `2`, `3`, `4` (tali counts)
  /// or `0` (khali). For a Western bar: `1` for the first group and `•`
  /// for the rest.
  final List<String> markers;
  final bool classical;

  /// The *theka*: one syllable per matra. Empty for Western meters.
  final List<String> bols;
  final String unitEn;
  final String unitHi;

  /// Total beats (matras) in one cycle.
  int get beats => groups.fold<int>(0, (a, b) => a + b);

  /// `4+4+4+4`, `3+2+2`.
  String get structure => groups.join('+');

  CyclePosition positionOf(int beat) {
    final b = ((beat % beats) + beats) % beats;
    var start = 0;
    for (var g = 0; g < groups.length; g++) {
      if (b < start + groups[g]) {
        return CyclePosition(beat: b, group: g, beatInGroup: b - start);
      }
      start += groups[g];
    }
    throw StateError('unreachable');
  }

  /// The marker of the group that beat [beat] belongs to, only on the first
  /// beat of that group; otherwise null.
  String? markerAt(int beat) {
    final p = positionOf(beat);
    return p.beatInGroup == 0 ? markers[p.group] : null;
  }

  BeatAccent accentOf(int beat) {
    final p = positionOf(beat);
    if (p.beatInGroup != 0) return BeatAccent.normal;
    // Beat one is always the strongest, even in Rupak where sam is written 0.
    if (p.beat == 0) return BeatAccent.strong;
    if (classical && markers[p.group] == '0') return BeatAccent.soft;
    return BeatAccent.medium;
  }

  /// The beat that follows [beat], wrapping at the end of the cycle.
  int next(int beat) => (beat + 1) % beats;

  /// First beat of every group.
  List<int> get groupStarts {
    final out = <int>[];
    var start = 0;
    for (final g in groups) {
      out.add(start);
      start += g;
    }
    return out;
  }

  String? bolAt(int beat) {
    if (bols.isEmpty) return null;
    return bols[((beat % beats) + beats) % beats];
  }

  @override
  List<Object?> get props => <Object?>[id, groups, markers];
}

/// Indian taals, each with its theka.
class Taals {
  const Taals._();

  static const RhythmCycle teental = RhythmCycle(
    id: 'teental',
    nameEn: 'Teental',
    nameHi: 'तीनताल',
    groups: <int>[4, 4, 4, 4],
    markers: <String>['X', '2', '0', '3'],
    classical: true,
    unitEn: 'matra',
    unitHi: 'मात्रा',
    bols: <String>[
      'Dha', 'Dhin', 'Dhin', 'Dha', //
      'Dha', 'Dhin', 'Dhin', 'Dha',
      'Dha', 'Tin', 'Tin', 'Ta',
      'Ta', 'Dhin', 'Dhin', 'Dha',
    ],
  );

  static const RhythmCycle jhaptaal = RhythmCycle(
    id: 'jhaptaal',
    nameEn: 'Jhaptaal',
    nameHi: 'झपताल',
    groups: <int>[2, 3, 2, 3],
    markers: <String>['X', '2', '0', '3'],
    classical: true,
    unitEn: 'matra',
    unitHi: 'मात्रा',
    bols: <String>[
      'Dhi', 'Na', //
      'Dhi', 'Dhi', 'Na',
      'Ti', 'Na',
      'Dhi', 'Dhi', 'Na',
    ],
  );

  static const RhythmCycle dadra = RhythmCycle(
    id: 'dadra',
    nameEn: 'Dadra',
    nameHi: 'दादरा',
    groups: <int>[3, 3],
    markers: <String>['X', '0'],
    classical: true,
    unitEn: 'matra',
    unitHi: 'मात्रा',
    bols: <String>['Dha', 'Dhi', 'Na', 'Dha', 'Tu', 'Na'],
  );

  static const RhythmCycle keherwa = RhythmCycle(
    id: 'keherwa',
    nameEn: 'Keherwa',
    nameHi: 'कहरवा',
    groups: <int>[4, 4],
    markers: <String>['X', '0'],
    classical: true,
    unitEn: 'matra',
    unitHi: 'मात्रा',
    bols: <String>['Dha', 'Ge', 'Na', 'Ti', 'Na', 'Ka', 'Dhi', 'Na'],
  );

  /// Rupak begins on a khali: sam is marked 0 and is the only taal with no
  /// tali on beat 1.
  static const RhythmCycle rupak = RhythmCycle(
    id: 'rupak',
    nameEn: 'Rupak',
    nameHi: 'रूपक',
    groups: <int>[3, 2, 2],
    markers: <String>['0', '2', '3'],
    classical: true,
    unitEn: 'matra',
    unitHi: 'मात्रा',
    bols: <String>['Ti', 'Ti', 'Na', 'Dhi', 'Na', 'Dhi', 'Na'],
  );

  static const List<RhythmCycle> all = <RhythmCycle>[
    teental,
    jhaptaal,
    dadra,
    keherwa,
    rupak,
  ];
}

/// Western time signatures. Beat counts are the *felt* pulse: 6/8 is two
/// groups of three, counted 1-2-3-4-5-6.
class Meters {
  const Meters._();

  static const RhythmCycle fourFour = RhythmCycle(
    id: '4/4',
    nameEn: '4/4',
    nameHi: '4/4',
    groups: <int>[2, 2],
    markers: <String>['1', '3'],
  );
  static const RhythmCycle threeFour = RhythmCycle(
    id: '3/4',
    nameEn: '3/4',
    nameHi: '3/4',
    groups: <int>[3],
    markers: <String>['1'],
  );
  static const RhythmCycle twoFour = RhythmCycle(
    id: '2/4',
    nameEn: '2/4',
    nameHi: '2/4',
    groups: <int>[2],
    markers: <String>['1'],
  );
  static const RhythmCycle sixEight = RhythmCycle(
    id: '6/8',
    nameEn: '6/8',
    nameHi: '6/8',
    groups: <int>[3, 3],
    markers: <String>['1', '4'],
  );
  static const RhythmCycle fiveFour = RhythmCycle(
    id: '5/4',
    nameEn: '5/4',
    nameHi: '5/4',
    groups: <int>[3, 2],
    markers: <String>['1', '4'],
  );
  static const RhythmCycle sevenEight = RhythmCycle(
    id: '7/8',
    nameEn: '7/8',
    nameHi: '7/8',
    groups: <int>[2, 2, 3],
    markers: <String>['1', '3', '5'],
  );

  static const List<RhythmCycle> all = <RhythmCycle>[
    fourFour,
    threeFour,
    twoFour,
    sixEight,
    fiveFour,
    sevenEight,
  ];
}

/// Every cycle for the metronome picker, Western first or classical first.
List<RhythmCycle> cyclesFor({required bool classicalFirst}) => classicalFirst
    ? <RhythmCycle>[...Taals.all, ...Meters.all]
    : <RhythmCycle>[...Meters.all, ...Taals.all];

/// Note-length vocabulary. Western names are for written notes; classical
/// terms describe a matra and the speed (laya) it is played at.
class NoteLength extends Equatable {
  const NoteLength(
    this.beats,
    this.western,
    this.classicalEn,
    this.classicalHi,
  );

  /// Length in beats (a crotchet is 1).
  final double beats;
  final String western;
  final String classicalEn;
  final String classicalHi;

  static const List<NoteLength> all = <NoteLength>[
    NoteLength(4, 'Semibreve', '4 matra', '4 मात्रा'),
    NoteLength(2, 'Minim', '2 matra', '2 मात्रा'),
    NoteLength(1, 'Crotchet', '1 matra', '1 मात्रा'),
    NoteLength(0.5, 'Quaver', 'Half matra (do-gun)', 'आधी मात्रा (दुगुन)'),
    NoteLength(
      0.25,
      'Semiquaver',
      'Quarter matra (chau-gun)',
      'चौथाई मात्रा (चौगुन)',
    ),
  ];

  @override
  List<Object?> get props => <Object?>[beats, western];
}

/// The three broad tempos of Indian music.
enum Laya {
  vilambit('Vilambit', 'विलंबित'),
  madhya('Madhya', 'मध्य'),
  drut('Drut', 'द्रुत');

  const Laya(this.en, this.hi);
  final String en;
  final String hi;

  /// A working split by matras per minute: below 60 is slow (vilambit), 60 to
  /// 150 is medium (madhya) and above that is fast (drut). Real laya is
  /// relative to the piece, so this is a guide, not a rule.
  static Laya forBpm(num bpm) {
    if (bpm < 60) return Laya.vilambit;
    if (bpm <= 150) return Laya.madhya;
    return Laya.drut;
  }
}
