import 'package:flutter_test/flutter_test.dart';
import 'package:sursaar/music/music_context.dart';
import 'package:sursaar/music/pitch.dart';
import 'package:sursaar/music/sa_setting.dart';
import 'package:sursaar/music/scales.dart';
import 'package:sursaar/music/swara.dart';
import 'package:sursaar/music/taal.dart';

void main() {
  group('pitch names', () {
    test('sharps, flats and wrapping', () {
      expect(Pitch.name(0), 'C');
      expect(Pitch.name(1), 'C#');
      expect(Pitch.name(1, flats: true), 'Db');
      expect(Pitch.name(-1), 'B');
      expect(Pitch.name(14), 'D');
    });

    test('parse accepts sharps, flats and rejects junk', () {
      expect(Pitch.parse('C'), 0);
      expect(Pitch.parse('c#'), 1);
      expect(Pitch.parse('Db'), 1);
      expect(Pitch.parse('Bb'), 10);
      expect(Pitch.parse('Cb'), 11);
      expect(Pitch.parse('E#'), 5);
      expect(Pitch.parse('H'), isNull);
      expect(Pitch.parse(''), isNull);
      expect(Pitch.parse('Cx'), isNull);
    });

    test('A4 is 440 Hz and C4 is middle C', () {
      expect(Pitch.hzOfMidi(69), closeTo(440, 1e-9));
      expect(Pitch.hzOfMidi(60), closeTo(261.6256, 1e-3));
      expect(Pitch.hzOfMidi(57), closeTo(220, 1e-9));
      expect(Pitch.hzOfMidi(69, a4: 432), closeTo(432, 1e-9));
      expect(Pitch.midi(9, 4), 69);
      expect(Pitch.midi(0, 4), 60);
    });
  });

  group('Sa to swara', () {
    // Sa = D, spelled out by hand.
    test('with Sa on D every swara lands where it should', () {
      const sa = SaSetting(pitchClass: 2);
      final expected = <int, Swara>{
        2: Swara.sa, // D
        3: Swara.reKomal, // D#
        4: Swara.re, // E
        5: Swara.gaKomal, // F
        6: Swara.ga, // F#
        7: Swara.ma, // G
        8: Swara.maTivra, // G#
        9: Swara.pa, // A
        10: Swara.dhaKomal, // A#
        11: Swara.dha, // B
        0: Swara.niKomal, // C
        1: Swara.ni, // C#
      };
      expected.forEach((pc, swara) => expect(sa.swaraOf(pc), swara));
    });

    for (var saPc = 0; saPc < 12; saPc++) {
      test('Sa on ${Pitch.name(saPc)} maps all twelve notes both ways', () {
        final sa = SaSetting(pitchClass: saPc);
        expect(sa.swaraOf(saPc), Swara.sa);
        expect(sa.swaraOf(saPc + 7), Swara.pa);
        expect(sa.swaraOf(saPc + 4), Swara.ga);
        expect(sa.swaraOf(saPc + 5), Swara.ma);
        expect(sa.swaraOf(saPc + 6), Swara.maTivra);
        final seen = <Swara>{};
        for (var pc = 0; pc < 12; pc++) {
          final swara = sa.swaraOf(pc);
          seen.add(swara);
          expect(sa.pitchClassOf(swara), pc, reason: 'round trip $pc');
        }
        expect(seen.length, 12);
      });
    }

    test('Sa moves, the swaras follow, and the octave carries', () {
      const b3 = SaSetting(pitchClass: 11, octave: 3);
      final c4 = b3.shifted(1);
      expect(c4.pitchClass, 0);
      expect(c4.octave, 4);
      expect(c4.hz(), closeTo(261.6256, 1e-3));
      expect(c4.shifted(-1), b3);
      expect(const SaSetting(pitchClass: 0, octave: 2).shifted(-1).octave, 2);
    });

    test('Sa frequency follows A4 and octave', () {
      expect(
        const SaSetting(pitchClass: 9, octave: 4).hz(),
        closeTo(440, 1e-9),
      );
      expect(
        const SaSetting(pitchClass: 9, octave: 3).hz(),
        closeTo(220, 1e-9),
      );
      expect(
        const SaSetting(pitchClass: 9, octave: 4).hz(a4: 432),
        closeTo(432, 1e-9),
      );
    });

    test('swara spellings carry komal and tivra', () {
      expect(Swara.sa.roman, 'Sa');
      expect(Swara.reKomal.roman, 're');
      expect(Swara.maTivra.roman, "Ma'");
      expect(Swara.maTivra.devanagari, 'म॑');
      expect(Swara.gaKomal.devanagari, 'ग॒');
      expect(Swara.values.where((s) => s.achal), <Swara>[Swara.sa, Swara.pa]);
      expect(Swara.values.where((s) => s.isKomal).length, 4);
      expect(Swara.fromSemitone(-1), Swara.ni);
    });
  });

  group('MusicContext', () {
    test('names lead with the chosen system and keep the other', () {
      const western = MusicContext(sa: SaSetting(pitchClass: 2));
      const classical = MusicContext(
        system: MusicSystem.classical,
        sa: SaSetting(pitchClass: 2),
      );
      final w = western.nameOf(9);
      expect((w.primary, w.secondary), ('A', 'Pa'));
      final c = classical.nameOf(9);
      expect((c.primary, c.secondary), ('Pa', 'A'));
      expect(classical.nameOf(9, devanagari: true).primary, 'प');
    });

    test('reference pitch is A4 in Western and Sa in classical', () {
      const w = MusicContext();
      expect(w.referenceHz, 440);
      final c = MusicContext(
        system: MusicSystem.classical,
        sa: const SaSetting(pitchClass: 2, octave: 3),
      );
      expect(c.referenceHz, closeTo(146.83, 0.01));
    });

    test('system parsing falls back to Western', () {
      expect(MusicSystem.parse('classical'), MusicSystem.classical);
      expect(MusicSystem.parse(null), MusicSystem.western);
      expect(MusicSystem.parse('x'), MusicSystem.western);
    });
  });

  group('scales and thaats', () {
    test('every scale starts on the root and ascends', () {
      for (final s in <ScaleDef>[...WesternScales.all, ...Thaats.all]) {
        expect(s.intervals.first, 0, reason: s.id);
        for (var i = 1; i < s.intervals.length; i++) {
          expect(s.intervals[i], greaterThan(s.intervals[i - 1]), reason: s.id);
        }
        expect(s.intervals.last, lessThan(12), reason: s.id);
      }
    });

    test('degree counts', () {
      expect(WesternScales.major.degreeCount, 7);
      expect(WesternScales.majorPentatonic.degreeCount, 5);
      expect(WesternScales.minorPentatonic.degreeCount, 5);
      expect(WesternScales.blues.degreeCount, 6);
      expect(Thaats.all.length, 10);
      for (final t in Thaats.all) {
        expect(t.degreeCount, 7, reason: t.id);
      }
    });

    test('G major and A natural minor', () {
      expect(WesternScales.major.pitchClasses(7), <int>[7, 9, 11, 0, 2, 4, 6]);
      expect(WesternScales.naturalMinor.pitchClasses(9), <int>[
        9,
        11,
        0,
        2,
        4,
        5,
        7,
      ]);
      expect(WesternScales.major.contains(7, 6), isTrue);
      expect(WesternScales.major.contains(7, 5), isFalse);
    });

    test('modes are rotations of the major scale', () {
      final major = WesternScales.major.intervals;
      List<int> mode(int degree) {
        final start = major[degree];
        return <int>[
          for (var i = 0; i < 7; i++)
            (major[(degree + i) % 7] - start + 12) % 12,
        ];
      }

      expect(WesternScales.dorian.intervals, mode(1));
      expect(WesternScales.phrygian.intervals, mode(2));
      expect(WesternScales.lydian.intervals, mode(3));
      expect(WesternScales.mixolydian.intervals, mode(4));
      expect(WesternScales.naturalMinor.intervals, mode(5));
      expect(WesternScales.locrian.intervals, mode(6));
    });

    test('thaats that match Western modes match them exactly', () {
      expect(Thaats.bilawal.intervals, WesternScales.major.intervals);
      expect(Thaats.khamaj.intervals, WesternScales.mixolydian.intervals);
      expect(Thaats.kafi.intervals, WesternScales.dorian.intervals);
      expect(Thaats.asavari.intervals, WesternScales.naturalMinor.intervals);
      expect(Thaats.bhairavi.intervals, WesternScales.phrygian.intervals);
      expect(Thaats.kalyan.intervals, WesternScales.lydian.intervals);
    });

    test('every thaat is sampurna: one form of each of the seven swaras', () {
      for (final t in Thaats.all) {
        final letters = t.swaras().map(
          (s) =>
              s.roman.toLowerCase()[0] +
              (s.roman.toLowerCase().startsWith('ma')
                  ? 'm'
                  : s.roman.toLowerCase().substring(1, 2)),
        );
        expect(letters.toSet().length, 7, reason: '${t.id}: $letters');
        final swaras = t.swaras();
        expect(swaras.first, Swara.sa);
        expect(swaras, contains(Swara.pa), reason: t.id);
      }
    });

    test('thaat degrees as swaras', () {
      expect(Thaats.bhairav.swaras(), <Swara>[
        Swara.sa,
        Swara.reKomal,
        Swara.ga,
        Swara.ma,
        Swara.pa,
        Swara.dhaKomal,
        Swara.ni,
      ]);
      expect(Thaats.kalyan.swaras()[3], Swara.maTivra);
      expect(Thaats.todi.swaras()[3], Swara.maTivra);
      expect(Thaats.todi.swaras()[1], Swara.reKomal);
    });

    test('a thaat on a movable Sa', () {
      // Bilawal from Sa = D is D major.
      expect(
        Thaats.bilawal.pitchClasses(2),
        WesternScales.major.pitchClasses(2),
      );
      expect(Thaats.byId('kafi'), same(Thaats.kafi));
      expect(Thaats.byId('nope'), isNull);
      expect(WesternScales.byId('blues'), same(WesternScales.blues));
    });

    test('ragas stay inside their thaat', () {
      for (final r in Ragas.all) {
        expect(r.aroha.first, lessThanOrEqualTo(0), reason: r.id);
        expect(r.aroha.last, 12, reason: r.id);
        expect(r.avaroha.first, 12, reason: r.id);
        expect(r.avaroha.last, 0, reason: r.id);
        final swaras = r.swaras.map((s) => s.semitone).toSet();
        expect(swaras, contains(r.vadi), reason: '${r.id} vadi');
        expect(swaras, contains(r.samvadi), reason: '${r.id} samvadi');
        if (r.id != 'desh') {
          // Desh borrows Ni shuddha on the way up from outside Khamaj.
          expect(
            swaras.difference(r.thaat.intervals.toSet()),
            isEmpty,
            reason: r.id,
          );
        }
      }
      expect(Ragas.yaman.thaat, Thaats.kalyan);
      expect(Ragas.bhupali.swaras.length, 5);
      expect(Ragas.byId('yaman'), Ragas.yaman);
    });
  });

  group('rhythm cycles', () {
    final lengths = <RhythmCycle, int>{
      Taals.teental: 16,
      Taals.jhaptaal: 10,
      Taals.dadra: 6,
      Taals.keherwa: 8,
      Taals.rupak: 7,
    };

    test('beat counts, structure and theka length', () {
      lengths.forEach((taal, beats) {
        expect(taal.beats, beats, reason: taal.id);
        expect(taal.markers.length, taal.groups.length, reason: taal.id);
        expect(taal.bols.length, beats, reason: '${taal.id} theka');
        expect(taal.classical, isTrue);
      });
      expect(Taals.teental.structure, '4+4+4+4');
      expect(Taals.jhaptaal.structure, '2+3+2+3');
      expect(Taals.rupak.structure, '3+2+2');
      expect(Taals.all.length, 5);
    });

    test('western meters count the felt pulse', () {
      expect(Meters.fourFour.beats, 4);
      expect(Meters.threeFour.beats, 3);
      expect(Meters.twoFour.beats, 2);
      expect(Meters.sixEight.beats, 6);
      expect(Meters.sixEight.groups, <int>[3, 3]);
      expect(Meters.fiveFour.beats, 5);
      expect(Meters.sevenEight.beats, 7);
      for (final m in Meters.all) {
        expect(m.markers.length, m.groups.length, reason: m.id);
        expect(m.classical, isFalse);
      }
    });

    test('teental markers: sam, tali, khali, tali', () {
      final t = Taals.teental;
      expect(
        <String?>[
          for (final b in <int>[0, 4, 8, 12]) t.markerAt(b),
        ],
        <String>['X', '2', '0', '3'],
      );
      expect(t.markerAt(1), isNull);
      expect(t.accentOf(0), BeatAccent.strong);
      expect(t.accentOf(4), BeatAccent.medium);
      expect(t.accentOf(8), BeatAccent.soft);
      expect(t.accentOf(12), BeatAccent.medium);
      expect(t.accentOf(5), BeatAccent.normal);
      // 13 on the theka is the second Ta of the last vibhag.
      expect(t.bolAt(8), 'Dha');
      expect(t.bolAt(9), 'Tin');
      expect(t.bolAt(12), 'Ta');
    });

    test('jhaptaal vibhags are 2, 3, 2, 3 with khali on the third', () {
      final t = Taals.jhaptaal;
      expect(t.groupStarts, <int>[0, 2, 5, 7]);
      expect(t.markerAt(5), '0');
      expect(t.accentOf(5), BeatAccent.soft);
      expect(t.accentOf(7), BeatAccent.medium);
      expect(
        t.positionOf(6),
        const CyclePosition(beat: 6, group: 2, beatInGroup: 1),
      );
    });

    test('rupak begins on a khali but beat one is still sam', () {
      final t = Taals.rupak;
      expect(t.markerAt(0), '0');
      expect(t.accentOf(0), BeatAccent.strong);
      expect(t.accentOf(3), BeatAccent.medium);
      expect(t.accentOf(5), BeatAccent.medium);
      expect(t.groupStarts, <int>[0, 3, 5]);
    });

    test('dadra and keherwa have one khali halfway', () {
      expect(Taals.dadra.accentOf(3), BeatAccent.soft);
      expect(Taals.keherwa.accentOf(4), BeatAccent.soft);
      expect(Taals.keherwa.accentOf(0), BeatAccent.strong);
    });

    test('western accents: bar start strong, group starts medium', () {
      expect(Meters.fourFour.accentOf(0), BeatAccent.strong);
      expect(Meters.fourFour.accentOf(2), BeatAccent.medium);
      expect(Meters.fourFour.accentOf(1), BeatAccent.normal);
      expect(Meters.sixEight.accentOf(3), BeatAccent.medium);
      expect(Meters.threeFour.accentOf(1), BeatAccent.normal);
    });

    test('a cycle wraps in both directions', () {
      for (final c in <RhythmCycle>[...Taals.all, ...Meters.all]) {
        expect(c.positionOf(c.beats), c.positionOf(0), reason: c.id);
        expect(c.positionOf(-1), c.positionOf(c.beats - 1), reason: c.id);
        expect(c.next(c.beats - 1), 0, reason: c.id);
        var beat = 0;
        for (var i = 0; i < c.beats * 2; i++) {
          beat = c.next(beat);
        }
        expect(beat, 0, reason: c.id);
      }
    });

    test('the cycle list leads with the chosen system', () {
      expect(cyclesFor(classicalFirst: true).first, Taals.teental);
      expect(cyclesFor(classicalFirst: false).first, Meters.fourFour);
      expect(cyclesFor(classicalFirst: true).length, 11);
    });

    test('note lengths and laya', () {
      expect(NoteLength.all.map((n) => n.western), contains('Crotchet'));
      expect(NoteLength.all.map((n) => n.western), contains('Quaver'));
      expect(
        NoteLength.all.firstWhere((n) => n.beats == 1).classicalEn,
        '1 matra',
      );
      expect(Laya.forBpm(40), Laya.vilambit);
      expect(Laya.forBpm(60), Laya.madhya);
      expect(Laya.forBpm(120), Laya.madhya);
      expect(Laya.forBpm(151), Laya.drut);
    });
  });
}
