import 'package:equatable/equatable.dart';

import 'pitch.dart';
import 'swara.dart';

/// A seven-note (or five/six-note) scale as semitone steps above its root.
///
/// Western scales are rooted on a tonic like C or G; classical thaats are
/// rooted on Sa. The arithmetic is the same, so one type serves both.
class ScaleDef extends Equatable {
  const ScaleDef({
    required this.id,
    required this.intervals,
    required this.nameEn,
    required this.nameHi,
    this.westernEquivalent,
  });

  final String id;

  /// Ascending semitones above the root, starting with 0.
  final List<int> intervals;
  final String nameEn;
  final String nameHi;

  /// For a thaat, the Western mode it matches (`Ionian`), if any.
  final String? westernEquivalent;

  int get degreeCount => intervals.length;

  /// Pitch classes of the scale built on [rootPitchClass].
  List<int> pitchClasses(int rootPitchClass) => <int>[
    for (final i in intervals) Pitch.wrap(rootPitchClass + i),
  ];

  /// Swaras of the scale when measured from Sa (root is Sa).
  List<Swara> swaras() => <Swara>[
    for (final i in intervals) Swara.fromSemitone(i),
  ];

  bool contains(int rootPitchClass, int pitchClass) =>
      pitchClasses(rootPitchClass).contains(Pitch.wrap(pitchClass));

  @override
  List<Object?> get props => <Object?>[id, intervals];
}

/// Western scales and modes.
class WesternScales {
  const WesternScales._();

  static const ScaleDef major = ScaleDef(
    id: 'major',
    intervals: <int>[0, 2, 4, 5, 7, 9, 11],
    nameEn: 'Major',
    nameHi: 'मेजर',
  );
  static const ScaleDef naturalMinor = ScaleDef(
    id: 'natural_minor',
    intervals: <int>[0, 2, 3, 5, 7, 8, 10],
    nameEn: 'Natural minor',
    nameHi: 'नेचुरल माइनर',
  );
  static const ScaleDef harmonicMinor = ScaleDef(
    id: 'harmonic_minor',
    intervals: <int>[0, 2, 3, 5, 7, 8, 11],
    nameEn: 'Harmonic minor',
    nameHi: 'हार्मोनिक माइनर',
  );
  static const ScaleDef melodicMinor = ScaleDef(
    id: 'melodic_minor',
    intervals: <int>[0, 2, 3, 5, 7, 9, 11],
    nameEn: 'Melodic minor (ascending)',
    nameHi: 'मेलोडिक माइनर (आरोह)',
  );
  static const ScaleDef dorian = ScaleDef(
    id: 'dorian',
    intervals: <int>[0, 2, 3, 5, 7, 9, 10],
    nameEn: 'Dorian',
    nameHi: 'डोरियन',
  );
  static const ScaleDef phrygian = ScaleDef(
    id: 'phrygian',
    intervals: <int>[0, 1, 3, 5, 7, 8, 10],
    nameEn: 'Phrygian',
    nameHi: 'फ्रिजियन',
  );
  static const ScaleDef lydian = ScaleDef(
    id: 'lydian',
    intervals: <int>[0, 2, 4, 6, 7, 9, 11],
    nameEn: 'Lydian',
    nameHi: 'लिडियन',
  );
  static const ScaleDef mixolydian = ScaleDef(
    id: 'mixolydian',
    intervals: <int>[0, 2, 4, 5, 7, 9, 10],
    nameEn: 'Mixolydian',
    nameHi: 'मिक्सोलिडियन',
  );
  static const ScaleDef locrian = ScaleDef(
    id: 'locrian',
    intervals: <int>[0, 1, 3, 5, 6, 8, 10],
    nameEn: 'Locrian',
    nameHi: 'लोक्रियन',
  );
  static const ScaleDef majorPentatonic = ScaleDef(
    id: 'major_pentatonic',
    intervals: <int>[0, 2, 4, 7, 9],
    nameEn: 'Major pentatonic',
    nameHi: 'मेजर पेंटाटोनिक',
  );
  static const ScaleDef minorPentatonic = ScaleDef(
    id: 'minor_pentatonic',
    intervals: <int>[0, 3, 5, 7, 10],
    nameEn: 'Minor pentatonic',
    nameHi: 'माइनर पेंटाटोनिक',
  );
  static const ScaleDef blues = ScaleDef(
    id: 'blues',
    intervals: <int>[0, 3, 5, 6, 7, 10],
    nameEn: 'Blues',
    nameHi: 'ब्लूज़',
  );

  static const List<ScaleDef> all = <ScaleDef>[
    major,
    naturalMinor,
    harmonicMinor,
    melodicMinor,
    dorian,
    phrygian,
    lydian,
    mixolydian,
    locrian,
    majorPentatonic,
    minorPentatonic,
    blues,
  ];

  static ScaleDef? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }
}

/// The ten thaats of Bhatkhande's system, each a parent scale for ragas.
class Thaats {
  const Thaats._();

  static const ScaleDef bilawal = ScaleDef(
    id: 'bilawal',
    intervals: <int>[0, 2, 4, 5, 7, 9, 11],
    nameEn: 'Bilawal',
    nameHi: 'बिलावल',
    westernEquivalent: 'Ionian (major)',
  );
  static const ScaleDef khamaj = ScaleDef(
    id: 'khamaj',
    intervals: <int>[0, 2, 4, 5, 7, 9, 10],
    nameEn: 'Khamaj',
    nameHi: 'खमाज',
    westernEquivalent: 'Mixolydian',
  );
  static const ScaleDef kafi = ScaleDef(
    id: 'kafi',
    intervals: <int>[0, 2, 3, 5, 7, 9, 10],
    nameEn: 'Kafi',
    nameHi: 'काफी',
    westernEquivalent: 'Dorian',
  );
  static const ScaleDef asavari = ScaleDef(
    id: 'asavari',
    intervals: <int>[0, 2, 3, 5, 7, 8, 10],
    nameEn: 'Asavari',
    nameHi: 'आसावरी',
    westernEquivalent: 'Aeolian (natural minor)',
  );
  static const ScaleDef bhairavi = ScaleDef(
    id: 'bhairavi',
    intervals: <int>[0, 1, 3, 5, 7, 8, 10],
    nameEn: 'Bhairavi',
    nameHi: 'भैरवी',
    westernEquivalent: 'Phrygian',
  );
  static const ScaleDef bhairav = ScaleDef(
    id: 'bhairav',
    intervals: <int>[0, 1, 4, 5, 7, 8, 11],
    nameEn: 'Bhairav',
    nameHi: 'भैरव',
  );
  static const ScaleDef poorvi = ScaleDef(
    id: 'poorvi',
    intervals: <int>[0, 1, 4, 6, 7, 8, 11],
    nameEn: 'Poorvi',
    nameHi: 'पूर्वी',
  );
  static const ScaleDef marwa = ScaleDef(
    id: 'marwa',
    intervals: <int>[0, 1, 4, 6, 7, 9, 11],
    nameEn: 'Marwa',
    nameHi: 'मारवा',
  );
  static const ScaleDef todi = ScaleDef(
    id: 'todi',
    intervals: <int>[0, 1, 3, 6, 7, 8, 11],
    nameEn: 'Todi',
    nameHi: 'तोड़ी',
  );
  static const ScaleDef kalyan = ScaleDef(
    id: 'kalyan',
    intervals: <int>[0, 2, 4, 6, 7, 9, 11],
    nameEn: 'Kalyan',
    nameHi: 'कल्याण',
    westernEquivalent: 'Lydian',
  );

  static const List<ScaleDef> all = <ScaleDef>[
    bilawal,
    khamaj,
    kafi,
    asavari,
    bhairavi,
    bhairav,
    poorvi,
    marwa,
    todi,
    kalyan,
  ];

  static ScaleDef? byId(String id) {
    for (final t in all) {
      if (t.id == id) return t;
    }
    return null;
  }
}

/// A raga in its common teaching form. [aroha] and [avaroha] are semitones
/// above the Sa of the middle octave; negative values are the lower octave and
/// 12 is the upper Sa.
class Raga extends Equatable {
  const Raga({
    required this.id,
    required this.nameEn,
    required this.nameHi,
    required this.thaat,
    required this.aroha,
    required this.avaroha,
    required this.vadi,
    required this.samvadi,
    required this.timeEn,
    required this.timeHi,
  });

  final String id;
  final String nameEn;
  final String nameHi;
  final ScaleDef thaat;
  final List<int> aroha;
  final List<int> avaroha;

  /// The most important note (semitones above Sa) and its companion.
  final int vadi;
  final int samvadi;
  final String timeEn;
  final String timeHi;

  /// The distinct swaras the raga uses, in ascending order.
  List<Swara> get swaras {
    final set = <int>{
      for (final s in aroha) Pitch.wrap(s),
      for (final s in avaroha) Pitch.wrap(s),
    }.toList()..sort();
    return <Swara>[for (final s in set) Swara.fromSemitone(s)];
  }

  @override
  List<Object?> get props => <Object?>[id];
}

class Ragas {
  const Ragas._();

  static const Raga yaman = Raga(
    id: 'yaman',
    nameEn: 'Yaman',
    nameHi: 'यमन',
    thaat: Thaats.kalyan,
    aroha: <int>[-1, 2, 4, 6, 9, 11, 12],
    avaroha: <int>[12, 11, 9, 7, 6, 4, 2, 0],
    vadi: 4,
    samvadi: 11,
    timeEn: 'Early evening',
    timeHi: 'संध्या (रात का पहला प्रहर)',
  );
  static const Raga bhupali = Raga(
    id: 'bhupali',
    nameEn: 'Bhupali',
    nameHi: 'भूपाली',
    thaat: Thaats.kalyan,
    aroha: <int>[0, 2, 4, 7, 9, 12],
    avaroha: <int>[12, 9, 7, 4, 2, 0],
    vadi: 4,
    samvadi: 9,
    timeEn: 'Evening',
    timeHi: 'सायं',
  );
  static const Raga bhairav = Raga(
    id: 'bhairav',
    nameEn: 'Bhairav',
    nameHi: 'भैरव',
    thaat: Thaats.bhairav,
    aroha: <int>[0, 1, 4, 5, 7, 8, 11, 12],
    avaroha: <int>[12, 11, 8, 7, 5, 4, 1, 0],
    vadi: 8,
    samvadi: 1,
    timeEn: 'Early morning',
    timeHi: 'प्रातःकाल',
  );
  static const Raga kafi = Raga(
    id: 'kafi',
    nameEn: 'Kafi',
    nameHi: 'काफी',
    thaat: Thaats.kafi,
    aroha: <int>[0, 2, 3, 5, 7, 9, 10, 12],
    avaroha: <int>[12, 10, 9, 7, 5, 3, 2, 0],
    vadi: 7,
    samvadi: 0,
    timeEn: 'Late night',
    timeHi: 'मध्य रात्रि',
  );
  static const Raga desh = Raga(
    id: 'desh',
    nameEn: 'Desh',
    nameHi: 'देश',
    thaat: Thaats.khamaj,
    aroha: <int>[0, 2, 5, 7, 11, 12],
    avaroha: <int>[12, 10, 9, 7, 5, 4, 2, 0],
    vadi: 2,
    samvadi: 7,
    timeEn: 'Night',
    timeHi: 'रात्रि',
  );
  static const Raga asavari = Raga(
    id: 'asavari',
    nameEn: 'Asavari',
    nameHi: 'आसावरी',
    thaat: Thaats.asavari,
    aroha: <int>[0, 2, 5, 7, 8, 12],
    avaroha: <int>[12, 10, 8, 7, 5, 3, 2, 0],
    vadi: 8,
    samvadi: 3,
    timeEn: 'Late morning',
    timeHi: 'दिन का दूसरा प्रहर',
  );

  static const List<Raga> all = <Raga>[
    yaman,
    bhupali,
    bhairav,
    kafi,
    desh,
    asavari,
  ];

  static Raga? byId(String id) {
    for (final r in all) {
      if (r.id == id) return r;
    }
    return null;
  }
}
