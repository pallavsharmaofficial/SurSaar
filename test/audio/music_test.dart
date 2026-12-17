import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sursaar/audio/controllers/sa_controller.dart';
import 'package:sursaar/audio/music/pitch_math.dart';
import 'package:sursaar/audio/music/sa.dart';
import 'package:sursaar/data/content/chord_library.dart';
import 'package:sursaar/music/music_context.dart';
import 'package:sursaar/music/sa_setting.dart';
import 'package:sursaar/screens/chords/capo.dart';
import 'package:sursaar/screens/chords/chord_shapes.dart';
import 'package:sursaar/tutor/chord_theory.dart';

ChordLibrary loadLibrary() {
  final json =
      jsonDecode(File('assets/data/chords.json').readAsStringSync())
          as Map<String, dynamic>;
  return ChordLibrary.fromJson(json);
}

/// The notes a voicing must contain: every chord tone, except that the fifth
/// of a four-note chord may be left out (C7 as x32310 is the standard shape).
Set<int> requiredTones(int root, Set<int> tones) =>
    tones.length >= 4 ? tones.difference(<int>{(root + 7) % 12}) : tones;

void main() {
  group('Sa to swara', () {
    final sa = SaPitch.fromNote(60); // C4
    String at(
      int midi, {
      MusicSystem system = MusicSystem.classical,
      bool hindi = false,
    }) => NoteLabels.label(midi, sa, system, hindi: hindi);

    test('Sa = C: the white keys are the shuddha swaras', () {
      expect(
        <String>[
          for (final m in <int>[60, 62, 64, 65, 67, 69, 71]) at(m),
        ],
        <String>['Sa', 'Re', 'Ga', 'Ma', 'Pa', 'Dha', 'Ni'],
      );
    });

    test('the black keys are komal, and tivra Ma', () {
      expect(at(61), 're');
      expect(at(63), 'ga');
      expect(at(66), "Ma'");
      expect(at(68), 'dha');
      expect(at(70), 'ni');
    });

    test('moving Sa moves every label: Sa = D, so D is Sa and F# is Ga', () {
      final d = SaPitch.fromNote(62);
      String l(int m) => NoteLabels.label(m, d, MusicSystem.classical);
      expect(l(62), 'Sa');
      expect(l(66), 'Ga');
      expect(l(69), 'Pa');
      expect(l(60), 'ni');
    });

    test('octaves share a name, in every octave', () {
      expect(NoteLabels.degreeOf(40, sa), NoteLabels.degreeOf(64, sa));
      expect(at(40), 'Ga');
    });

    test('Western mode ignores Sa', () {
      expect(at(61, system: MusicSystem.western), 'C#');
      expect(
        NoteLabels.label(64, SaPitch.fromNote(50), MusicSystem.western),
        'E',
      );
    });

    test('the other vocabulary is offered as the second line', () {
      expect(NoteLabels.otherLabel(64, sa, MusicSystem.western), 'Ga');
      expect(NoteLabels.otherLabel(64, sa, MusicSystem.classical), 'E');
    });

    test('Devanagari labels', () {
      expect(at(64, hindi: true), 'ग');
      expect(at(60, hindi: true), 'सा');
    });

    test('Sa can sit between semitones; labels use the nearest note', () {
      final between = SaPitch(60.3);
      expect(between.nearestMidi, 60);
      expect(between.centsOffNearest, closeTo(30, 1e-9));
      expect(NoteLabels.label(60, between, MusicSystem.classical), 'Sa');
      expect(between.hz, closeTo(PitchMath.midiToHz(60.3), 1e-9));
    });

    test('A4 moves Sa in Hz', () {
      expect(const SaPitch(57).hzAt(a4: 432), closeTo(216, 1e-9));
    });

    test('major scale from Sa is Bilawal: Sa Re Ga Ma Pa Dha Ni', () {
      final ctl = SaController(
        context: const MusicContext(system: MusicSystem.classical),
      );
      ctl.setSaNote(60);
      ctl.setScale('major');
      expect(
        <int>[
          for (var m = 60; m < 72; m++)
            if (ctl.inScale(m)) m - 60,
        ],
        <int>[0, 2, 4, 5, 7, 9, 11],
      );
    });

    test('one Sa drives everything: changing it relabels and notifies', () {
      final ctl = SaController();
      MusicContext? published;
      ctl.onContextChanged = (c) => published = c;
      var notified = 0;
      ctl.addListener(() => notified++);
      ctl.setSystem(MusicSystem.classical);
      ctl.setSaNote(50); // D3
      expect(ctl.label(50), 'Sa');
      expect(ctl.label(54), 'Ga');
      expect(ctl.saLabel, 'D3');
      expect(published!.sa.pitchClass, 2);
      expect(published!.sa.octave, 3);
      expect(notified, 2);
      ctl.setFineCents(20);
      expect(ctl.saLabel, 'D3 +20¢');
      expect(ctl.saHz, closeTo(PitchMath.midiToHz(50.2), 1e-9));
      // The shell changing Sa flows the other way.
      ctl.applyMusicContext(
        published!.copyWith(sa: const SaSetting(pitchClass: 9, octave: 3)),
      );
      expect(ctl.label(57), 'Sa');
    });

    test('capo is clamped to the neck', () {
      final ctl = SaController()..setCapo(20);
      expect(ctl.capo, 12);
      ctl.setCapo(-3);
      expect(ctl.capo, 0);
    });
  });

  group('pitch maths', () {
    test('A4 is 440 Hz, middle C is 261.63', () {
      expect(PitchMath.midiToHz(69), 440);
      expect(PitchMath.midiToHz(60), closeTo(261.626, 0.001));
      expect(PitchMath.hzToMidi(440), closeTo(69, 1e-12));
    });
    test('parse note names', () {
      expect(PitchMath.parseNote('E2'), 40);
      expect(PitchMath.parseNote('C#3'), 49);
      expect(PitchMath.parseNote('Bb1'), 34);
      expect(PitchMath.parseNote('H2'), isNull);
    });
  });

  group('chord shapes against theory', () {
    final library = loadLibrary();

    test(
      'every generated shape sounds exactly the chord tones, root in the bass',
      () {
        var checked = 0;
        for (var root = 0; root < 12; root++) {
          for (final q in ChordShapes.qualities) {
            final tones = ChordShapes.tonesOf(root, q);
            expect(tones, isNotEmpty);
            for (final shape in ChordShapes.shapesFor(
              root,
              q,
              library: library,
            )) {
              final v = shape.voicing;
              final name =
                  '${v.name} ${shape.family}@${shape.position} ${v.frets}';
              expect(
                v.pitchClasses.difference(tones),
                isEmpty,
                reason: 'extra note in $name',
              );
              expect(
                v.pitchClasses.containsAll(requiredTones(root, tones)),
                isTrue,
                reason: 'missing note in $name',
              );
              // Lowest sounding string carries the root (no inversions).
              final bass = v.midiNotes.first % 12;
              expect(bass, root, reason: 'bass of $name');
              expect(v.frets.length, 6);
              expect(v.maxFret, lessThanOrEqualTo(15), reason: name);
              checked++;
            }
          }
        }
        expect(checked, greaterThan(300));
      },
    );

    test('known open chords match the textbook', () {
      expect(library.voicingFor('C')!.frets, <int>[-1, 3, 2, 0, 1, 0]);
      expect(library.voicingFor('G')!.frets, <int>[3, 2, 0, 0, 0, 3]);
      expect(library.voicingFor('D')!.frets, <int>[-1, -1, 0, 2, 3, 2]);
      expect(library.voicingFor('E')!.frets, <int>[0, 2, 2, 1, 0, 0]);
      expect(library.voicingFor('A')!.frets, <int>[-1, 0, 2, 2, 2, 0]);
      expect(library.voicingFor('Am')!.frets, <int>[-1, 0, 2, 2, 1, 0]);
      expect(library.voicingFor('Em')!.frets, <int>[0, 2, 2, 0, 0, 0]);
      expect(library.voicingFor('Dm')!.frets, <int>[-1, -1, 0, 2, 3, 1]);
      expect(library.voicingFor('G7')!.frets, <int>[3, 2, 0, 0, 0, 1]);
    });

    test('known barre shapes: F, Bm, Bb, F#m, Bb7', () {
      List<int> firstBarre(int root, String suffix) {
        final q = ChordShapes.qualities.firstWhere((q) => q.suffix == suffix);
        return ChordShapes.shapesFor(
          root,
          q,
          library: library,
        ).firstWhere((s) => !s.isOpen).voicing.frets;
      }

      expect(firstBarre(5, ''), <int>[1, 3, 3, 2, 1, 1]); // F: E-shape @1
      expect(firstBarre(11, 'm'), <int>[-1, 2, 4, 4, 3, 2]); // Bm: A-shape @2
      expect(firstBarre(10, ''), <int>[-1, 1, 3, 3, 3, 1]); // Bb: A-shape @1
      expect(firstBarre(6, 'm'), <int>[2, 4, 4, 2, 2, 2]); // F#m: E-shape @2
      expect(firstBarre(10, '7'), <int>[-1, 1, 3, 1, 3, 1]); // Bb7: A-shape @1
    });

    test('every chord has several shapes up the neck', () {
      for (var root = 0; root < 12; root++) {
        final shapes = ChordShapes.shapesFor(
          root,
          ChordShapes.qualities.first,
          library: library,
        );
        expect(
          shapes.length,
          greaterThanOrEqualTo(3),
          reason: ChordShapes.rootNames[root],
        );
        final positions = shapes.map((s) => s.position).toList();
        expect(positions, orderedEquals(<int>[...positions]..sort()));
      }
    });

    test('barre shapes carry a barre; open shapes do not', () {
      final shapes = ChordShapes.shapesFor(
        5,
        ChordShapes.qualities.first,
        library: library,
      );
      expect(
        shapes
            .where((s) => s.family == 'E' || s.family == 'A')
            .every((s) => s.hasBarre),
        isTrue,
      );
      expect(shapes.where((s) => s.isOpen).every((s) => !s.hasBarre), isTrue);
    });

    test('the stored library itself is in tune with theory', () {
      final bad = <String>[];
      for (final name in library.knownChords) {
        final v = library.voicingFor(name)!;
        final want = ChordTheory.tones(name);
        if (want.isEmpty) continue;
        final root = ChordLibrary.rootIndex(ChordLibrary.normalizeName(name));
        if (!v.pitchClasses.containsAll(requiredTones(root, want))) {
          bad.add('$name ${v.frets}');
        }
      }
      expect(bad, isEmpty, reason: 'library voicings missing chord tones');
    });
  });

  group('capo', () {
    test('capo 2 + D shape sounds E', () {
      expect(Capo.soundingFor('D', 2), 'E');
      expect(Capo.shapeFor('E', 2), 'D');
    });
    test('slash chords move both notes', () {
      expect(Capo.transpose('G/B', 2), 'A/C#');
      expect(Capo.shapeFor('A/C#', 2), 'G/B');
    });
    test('wraps around the octave', () {
      expect(Capo.shapeFor('C', 3), 'A');
      expect(Capo.soundingFor('B', 1), 'C');
    });
    test('suggests the capo that makes Bb F Gm Eb into open shapes', () {
      final best = Capo.suggest(<String>['Bb', 'F', 'Gm', 'Eb']).first;
      // Capo 3 -> G D Em C: all open.
      expect(best.fret, 3);
      expect(best.shapes, <String>['G', 'D', 'Em', 'C']);
      expect(best.easyCount, 4);
    });
    test('a chart already in open chords needs no capo', () {
      expect(Capo.suggest(<String>['G', 'C', 'D', 'Em']).first.fret, 0);
    });
  });
}
