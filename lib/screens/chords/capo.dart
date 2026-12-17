import '../../data/content/chord_library.dart';
import '../../models/chord_voicing.dart';

/// Capo arithmetic.
///
/// A capo at fret N raises every string by N semitones. A guitarist uses it
/// the other way round too: the song says F, the singer wants it higher, so
/// capo 3 and play D shapes... or the song uses hard barre chords and a capo
/// turns them into open shapes.
class Capo {
  const Capo._();

  /// Moves a chord name by [semitones] (slash bass included).
  static String transpose(String chord, int semitones) {
    final name = ChordLibrary.normalizeName(chord);
    final parts = name.split('/');
    String shift(String part) {
      final root = ChordLibrary.rootIndex(part);
      if (root < 0) return part;
      final suffix = ChordLibrary.suffixOf(part);
      return '${kNoteNames[((root + semitones) % 12 + 12) % 12]}$suffix';
    }

    return parts.map(shift).join('/');
  }

  /// The shape to finger so that [sounding] comes out with a capo at [fret].
  static String shapeFor(String sounding, int fret) =>
      transpose(sounding, -fret);

  /// The chord that comes out when [shape] is fingered with a capo at [fret].
  static String soundingFor(String shape, int fret) => transpose(shape, fret);

  /// Chords that need no barre at the nut.
  static const Set<String> _easy = <String>{
    'C', 'D', 'E', 'G', 'A', 'Am', 'Dm', 'Em', //
    'C7', 'D7', 'E7', 'G7', 'A7', 'B7', 'Am7', 'Dm7', 'Em7', //
    'Cmaj7', 'Dmaj7', 'Emaj7', 'Gmaj7', 'Amaj7', 'Cadd9', 'Dsus2', //
    'Dsus4', 'Asus2', 'Asus4', 'Esus4', 'A7sus4', 'E7sus4', 'E5', 'A5', 'D5',
  };

  static bool isEasy(String shape) =>
      _easy.contains(ChordLibrary.normalizeName(shape).split('/').first);

  /// Capo positions (0-9) ranked by how many of [soundingChords] become
  /// open-position shapes. Ties favour the lower fret.
  static List<CapoSuggestion> suggest(List<String> soundingChords) {
    final out = <CapoSuggestion>[];
    for (var fret = 0; fret <= 9; fret++) {
      final shapes = <String>[
        for (final c in soundingChords) shapeFor(c, fret),
      ];
      final easy = shapes.where(isEasy).length;
      out.add(CapoSuggestion(fret, shapes, easy));
    }
    out.sort((a, b) {
      final byEasy = b.easyCount.compareTo(a.easyCount);
      return byEasy != 0 ? byEasy : a.fret.compareTo(b.fret);
    });
    return out;
  }
}

class CapoSuggestion {
  const CapoSuggestion(this.fret, this.shapes, this.easyCount);

  final int fret;
  final List<String> shapes;
  final int easyCount;
}
