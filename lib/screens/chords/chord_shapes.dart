import '../../data/content/chord_library.dart';
import '../../models/chord_voicing.dart';
import '../../tutor/chord_theory.dart';

/// A chord quality: its suffix in a chord name and its names for display.
class ChordQuality {
  const ChordQuality(this.suffix, this.nameEn, this.nameHi);

  /// `''` for major, `m`, `7`, `maj7` ... the same suffixes the rest of the
  /// app (and `ChordTheory`) uses.
  final String suffix;
  final String nameEn;
  final String nameHi;

  String name(bool hindi) => hindi ? nameHi : nameEn;
}

/// One playable way of fingering a chord.
class ChordShape {
  const ChordShape({
    required this.voicing,
    required this.family,
    required this.position,
  });

  final ChordVoicing voicing;

  /// `open`, `E`, `A` or `D`: the open chord this shape is built on.
  final String family;

  /// The fret the root sits on (0 for open chords).
  final int position;

  bool get isOpen => family == 'open';
  bool get hasBarre => voicing.barres.isNotEmpty;
}

class _Template {
  const _Template(
    this.family,
    this.rootString,
    this.rel,
    this.fingers, {
    this.barre,
  });

  final String family;

  /// 0 = low E, 1 = A, 2 = D.
  final int rootString;

  /// Frets relative to the root fret; -1 = muted.
  final List<int> rel;
  final List<int> fingers;

  /// Strings the index finger lays across at the root fret.
  final (int, int)? barre;

  /// A second, smaller barre (the ring finger across three strings).
  String get label => switch (family) {
    'E' => 'E-shape barre',
    'A' => 'A-shape barre',
    _ => 'D-shape (top four strings)',
  };
}

/// Chord shapes for any root and quality.
///
/// Open chords come from the chord library. Everything else is a movable
/// shape: a template written once relative to its root fret and slid up the
/// neck, so one table gives every root. Each shape is verified in the tests
/// against the chord's notes from `ChordTheory`.
class ChordShapes {
  const ChordShapes._();

  static const List<ChordQuality> qualities = <ChordQuality>[
    ChordQuality('', 'Major', 'मेजर'),
    ChordQuality('m', 'Minor', 'माइनर'),
    ChordQuality('7', 'Dominant 7', 'डोमिनेंट 7'),
    ChordQuality('m7', 'Minor 7', 'माइनर 7'),
    ChordQuality('maj7', 'Major 7', 'मेजर 7'),
    ChordQuality('sus2', 'Sus2', 'सस2'),
    ChordQuality('sus4', 'Sus4', 'सस4'),
    ChordQuality('add9', 'Add9', 'ऐड9'),
    ChordQuality('6', '6', '6'),
    ChordQuality('m6', 'Minor 6', 'माइनर 6'),
    ChordQuality('9', '9', '9'),
    ChordQuality('dim', 'Diminished', 'डिमिनिश्ड'),
    ChordQuality('aug', 'Augmented', 'ऑगमेंटेड'),
    ChordQuality('5', 'Power chord', 'पावर कॉर्ड'),
  ];

  static const List<String> rootNames = <String>[
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B', //
  ];

  /// How a root is written for display: `C#/Db`.
  static const List<String> rootLabels = <String>[
    'C',
    'C#/Db',
    'D',
    'D#/Eb',
    'E',
    'F',
    'F#/Gb',
    'G',
    'G#/Ab',
    'A',
    'A#/Bb',
    'B', //
  ];

  static const Map<int, int> _openPitchClass = <int, int>{0: 4, 1: 9, 2: 2};

  static const Map<String, List<_Template>>
  _templates = <String, List<_Template>>{
    '': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 2, 2, 1, 0, 0],
        <int>[1, 3, 4, 2, 1, 1],
        barre: (0, 5),
      ),
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 2, 2, 0],
        <int>[0, 1, 3, 3, 3, 1],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 3, 2], <int>[0, 0, 1, 3, 4, 2]),
    ],
    'm': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 2, 2, 0, 0, 0],
        <int>[1, 3, 4, 1, 1, 1],
        barre: (0, 5),
      ),
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 2, 1, 0],
        <int>[0, 1, 3, 4, 2, 1],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 3, 1], <int>[0, 0, 1, 3, 4, 2]),
    ],
    '7': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 2, 0, 1, 0, 0],
        <int>[1, 3, 1, 2, 1, 1],
        barre: (0, 5),
      ),
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 0, 2, 0],
        <int>[0, 1, 3, 1, 4, 1],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 1, 2], <int>[0, 0, 1, 3, 2, 4]),
    ],
    'm7': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 2, 0, 0, 0, 0],
        <int>[1, 3, 1, 1, 1, 1],
        barre: (0, 5),
      ),
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 0, 1, 0],
        <int>[0, 1, 3, 1, 2, 1],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 1, 1], <int>[0, 0, 1, 3, 2, 2]),
    ],
    'maj7': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 2, 1, 1, 0, 0],
        <int>[1, 4, 2, 3, 1, 1],
        barre: (0, 5),
      ),
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 1, 2, 0],
        <int>[0, 1, 3, 2, 4, 1],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 2, 2], <int>[0, 0, 1, 2, 3, 4]),
    ],
    'sus2': <_Template>[
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 2, 0, 0],
        <int>[0, 1, 3, 4, 1, 1],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 3, 0], <int>[0, 0, 1, 3, 4, 1]),
    ],
    'sus4': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 2, 2, 2, 0, 0],
        <int>[1, 3, 3, 4, 1, 1],
        barre: (0, 5),
      ),
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 2, 3, 0],
        <int>[0, 1, 2, 3, 4, 1],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 3, 3], <int>[0, 0, 1, 2, 3, 4]),
    ],
    'add9': <_Template>[
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 4, 2, 0],
        <int>[0, 1, 2, 4, 3, 1],
        barre: (1, 5),
      ),
    ],
    '6': <_Template>[
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 2, 2, 2],
        <int>[0, 1, 3, 3, 3, 3],
        barre: (1, 5),
      ),
      _Template('D', 2, <int>[-1, -1, 0, 2, 0, 2], <int>[0, 0, 1, 3, 1, 4]),
    ],
    'm6': <_Template>[
      _Template(
        'A',
        1,
        <int>[-1, 0, 2, 2, 1, 2],
        <int>[0, 1, 3, 4, 2, 4],
        barre: (1, 5),
      ),
    ],
    '9': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 2, 0, 1, 0, 2],
        <int>[1, 3, 1, 2, 1, 4],
        barre: (0, 5),
      ),
    ],
    'dim': <_Template>[
      _Template(
        'E',
        0,
        <int>[0, 1, 2, 0, -1, -1],
        <int>[1, 2, 4, 1, 0, 0],
        barre: (0, 3),
      ),
      _Template('A', 1, <int>[-1, 0, 1, 2, 1, -1], <int>[0, 1, 2, 4, 3, 0]),
      _Template('D', 2, <int>[-1, -1, 0, 1, 3, 1], <int>[0, 0, 1, 2, 4, 3]),
    ],
    'aug': <_Template>[
      _Template('A', 1, <int>[-1, 0, 3, 2, 2, 1], <int>[0, 1, 4, 3, 2, 1]),
      _Template('D', 2, <int>[-1, -1, 0, 3, 3, 2], <int>[0, 0, 1, 4, 3, 2]),
    ],
    '5': <_Template>[
      _Template('E', 0, <int>[0, 2, 2, -1, -1, -1], <int>[1, 3, 4, 0, 0, 0]),
      _Template('A', 1, <int>[-1, 0, 2, 2, -1, -1], <int>[0, 1, 3, 4, 0, 0]),
    ],
  };

  /// Chord name such as `C#m7`.
  static String nameOf(int root, ChordQuality quality) =>
      '${rootNames[root % 12]}${quality.suffix}';

  /// Every way to play the chord: the open voicing first, then the movable
  /// shapes from the bottom of the neck upward.
  static List<ChordShape> shapesFor(
    int root,
    ChordQuality quality, {
    ChordLibrary? library,
    int maxFret = 15,
  }) {
    final name = nameOf(root, quality);
    final shapes = <ChordShape>[];

    if (library != null &&
        library.knownChords.contains(ChordLibrary.normalizeName(name))) {
      final stored = library.voicingFor(name);
      if (stored != null && stored.barres.isEmpty && stored.maxFret <= 5) {
        shapes.add(ChordShape(voicing: stored, family: 'open', position: 0));
      }
    }

    final templates = _templates[quality.suffix] ?? const <_Template>[];
    final moved = <ChordShape>[];
    for (final t in templates) {
      final base = (root - _openPitchClass[t.rootString]! + 12) % 12;
      // At fret 0 the template is just the open chord, which is covered
      // above; so slide it up an octave instead.
      for (final r in <int>[if (base > 0) base, base + 12]) {
        final frets = <int>[for (final f in t.rel) f < 0 ? -1 : f + r];
        final top = frets.fold<int>(0, (m, f) => f > m ? f : m);
        if (top > maxFret || r > maxFret - 2) continue;
        final barres = <Barre>[];
        if (t.barre != null) {
          barres.add(
            Barre(fret: r, startString: t.barre!.$1, endString: t.barre!.$2),
          );
          // A-shape barres carry the ring finger across three strings.
          if (t.family == 'A' &&
              t.rel[2] == 2 &&
              t.rel[3] == 2 &&
              t.rel[4] == 2) {
            barres.add(
              Barre(fret: r + 2, startString: 2, endString: 4, finger: 3),
            );
          }
        }
        moved.add(
          ChordShape(
            voicing: ChordVoicing(
              name: name,
              frets: frets,
              fingers: t.fingers,
              baseFret: r,
              barres: barres,
              label: t.label,
            ),
            family: t.family,
            position: r,
          ),
        );
      }
    }
    moved.sort((a, b) => a.position.compareTo(b.position));
    shapes.addAll(moved);
    return shapes;
  }

  /// Chord tones (pitch classes) from the shared theory table.
  static Set<int> tonesOf(int root, ChordQuality quality) =>
      ChordTheory.tones(nameOf(root, quality));
}
