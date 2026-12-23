import 'package:flutter_test/flutter_test.dart';
import 'package:sursaar/audio/engine/lookahead_scheduler.dart';
import 'package:sursaar/audio/music/rhythm.dart';
import 'package:sursaar/models/strumming_pattern.dart';
import 'package:sursaar/music/taal.dart';

import 'fake_backend.dart';

void main() {
  group('taal cycles', () {
    test('beat counts', () {
      expect(Taals.teental.beats, 16);
      expect(Taals.jhaptaal.beats, 10);
      expect(Taals.dadra.beats, 6);
      expect(Taals.keherwa.beats, 8);
      expect(Taals.rupak.beats, 7);
    });

    test('vibhag add up to the cycle, with a bol and marker for each', () {
      for (final t in Taals.all) {
        expect(t.groups.reduce((a, b) => a + b), t.beats, reason: t.id);
        expect(t.bols.length, t.beats, reason: t.id);
        expect(t.markers.length, t.groups.length, reason: t.id);
      }
    });

    List<int> beatsWith(RhythmCycle c, BeatAccent a) => <int>[
      for (var i = 0; i < c.beats; i++)
        if (c.accentOf(i) == a) i + 1,
    ];

    test('teental: sam on 1, claps on 5 and 13, khali on 9', () {
      final t = Taals.teental;
      expect(beatsWith(t, BeatAccent.strong), <int>[1]);
      expect(beatsWith(t, BeatAccent.medium), <int>[5, 13]);
      expect(beatsWith(t, BeatAccent.soft), <int>[9]);
      expect(t.markers, <String>['X', '2', '0', '3']);
    });

    test('jhaptaal 2+3+2+3: sam 1, claps 3 and 8, khali 6', () {
      final t = Taals.jhaptaal;
      expect(t.groups, <int>[2, 3, 2, 3]);
      expect(t.groupStarts, <int>[0, 2, 5, 7]);
      expect(beatsWith(t, BeatAccent.strong), <int>[1]);
      expect(beatsWith(t, BeatAccent.medium), <int>[3, 8]);
      expect(beatsWith(t, BeatAccent.soft), <int>[6]);
    });

    test('dadra 3+3 and keherwa 4+4 have one khali, in the middle', () {
      expect(beatsWith(Taals.dadra, BeatAccent.soft), <int>[4]);
      expect(beatsWith(Taals.keherwa, BeatAccent.soft), <int>[5]);
    });

    test('rupak 3+2+2: claps on 4 and 6, the sam is written 0', () {
      final t = Taals.rupak;
      expect(t.groups, <int>[3, 2, 2]);
      expect(t.markers, <String>['0', '2', '3']);
      expect(beatsWith(t, BeatAccent.medium), <int>[4, 6]);
      expect(t.accentOf(0), BeatAccent.strong); // beat one is always felt
    });

    test('the click for sam is louder than a clap, khali softest', () {
      expect(
        RhythmBuilder.clickGain(BeatAccent.strong),
        greaterThan(RhythmBuilder.clickGain(BeatAccent.medium)),
      );
      expect(
        RhythmBuilder.clickGain(BeatAccent.medium),
        greaterThan(RhythmBuilder.clickGain(BeatAccent.soft)),
      );
    });

    test(
      'a full teental cycle is audible as 16 clicks with the right voices',
      () {
        final s = RhythmBuilder.build(meter: Taals.teental, bpm: 90);
        final ids = s.cycle.map((e) => e.cues.single.bufferId).toList();
        expect(ids.length, 16);
        expect(ids[0], RhythmBuilder.clickSam);
        expect(ids[4], RhythmBuilder.clickTaali);
        expect(ids[8], RhythmBuilder.clickKhali);
        expect(ids[12], RhythmBuilder.clickTaali);
        expect(ids[1], RhythmBuilder.clickNormal);
      },
    );
  });

  group('sequence building', () {
    test('step length follows tempo and subdivision', () {
      final s = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 120,
        subdivision: 2,
      );
      expect(s.stepSec, closeTo(0.25, 1e-12));
      expect(s.cycle.length, 8);
      final t = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 90,
        subdivision: 3,
      );
      expect(t.stepSec, closeTo(60 / 90 / 3, 1e-12));
    });

    test('accent on the first beat only', () {
      final s = RhythmBuilder.build(meter: Meters.fourFour, bpm: 100);
      final ids = s.cycle.map((e) => e.cues.single.bufferId).toList();
      expect(ids.first, RhythmBuilder.clickSam);
      expect(ids.where((i) => i == RhythmBuilder.clickSam).length, 1);
    });

    test('accents off flattens every beat', () {
      final s = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 100,
        accents: false,
      );
      expect(s.cycle.map((e) => e.cues.single.bufferId).toSet(), <String>{
        RhythmBuilder.clickNormal,
      });
    });

    test('count-in comes first and then the cycle repeats', () {
      final s = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 100,
        countInBeats: 4,
      );
      expect(s.countIn.length, 4);
      expect(s.isCountIn(3), isTrue);
      expect(s.isCountIn(4), isFalse);
      expect(s.stepAt(4).beat, 0);
      expect(s.stepAt(4 + 4).beat, 0);
      expect(s.stepAt(4 + 5).beat, 1);
    });

    test('subdivision ticks are quieter than beat clicks', () {
      final s = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 100,
        subdivision: 4,
      );
      expect(s.cycle.length, 16);
      expect(s.cycle[1].cues.single.bufferId, RhythmBuilder.clickSub);
      expect(
        s.cycle[1].cues.single.gain,
        lessThan(s.cycle[0].cues.single.gain),
      );
    });

    test('a strum layer puts strokes on the right eighth notes', () {
      final pattern = StrummingPattern.parse('D - D U - U D U');
      final s = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 100,
        strum: StrumLayer(
          pattern: pattern,
          chordIds: const <String>['chord:G'],
        ),
      );
      expect(s.stepsPerBeat, 2);
      final strokes = <String>[
        for (final step in s.cycle)
          step.cues
              .where((c) => c.bufferId.startsWith('chord:'))
              .map((c) => c.bufferId)
              .join(),
      ];
      expect(strokes, <String>[
        'chord:G:d',
        '',
        'chord:G:d',
        'chord:G:u',
        '',
        'chord:G:u',
        'chord:G:d',
        'chord:G:u',
      ]);
    });

    test('a progression cycles one chord per bar', () {
      final s = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 100,
        strum: StrumLayer(
          pattern: StrummingPattern.parse('D - - - D - - -'),
          chordIds: const <String>['a', 'b', 'c'],
        ),
      );
      expect(s.cycle.length, 24);
      String chordAt(int i) =>
          s.cycle[i].cues.firstWhere((c) => c.bufferId.endsWith(':d')).bufferId;
      expect(chordAt(0), 'a:d');
      expect(chordAt(8), 'b:d');
      expect(chordAt(16), 'c:d');
    });
  });

  group('tap tempo', () {
    test('four taps 500 ms apart give 120 BPM', () {
      final tap = TapTempo();
      double? bpm;
      for (var i = 0; i < 4; i++) {
        bpm = tap.tap(1000000 + i * 500000);
      }
      expect(bpm, closeTo(120, 0.01));
    });

    test('the first tap gives nothing, a long pause starts over', () {
      final tap = TapTempo();
      expect(tap.tap(0), isNull);
      tap.tap(500000);
      expect(tap.tap(10000000), isNull);
    });

    test('one stray slow tap does not drag the tempo (median)', () {
      final tap = TapTempo();
      var t = 0;
      double? bpm;
      for (final gap in <int>[500, 500, 500, 900, 500]) {
        t += gap * 1000;
        bpm = tap.tap(t);
      }
      expect(bpm, closeTo(120, 0.5));
    });
  });

  group('lookahead scheduler', () {
    late FakeBackend backend;
    late LookaheadScheduler scheduler;

    setUp(() {
      backend = FakeBackend();
      scheduler = LookaheadScheduler(backend);
    });

    void run(double seconds, {double tick = 0.025, double jitter = 0}) {
      final end = backend.clock + seconds;
      var i = 0;
      while (backend.clock < end) {
        backend.clock += tick + (i++ % 7 == 3 ? jitter : 0);
        scheduler.tick();
      }
    }

    test('120 BPM lands every click exactly 0.5 s apart, for two minutes', () {
      final seq = RhythmBuilder.build(meter: Meters.fourFour, bpm: 120);
      scheduler.start(seq, startAt: 0.1);
      run(120, jitter: 0.03);
      final clicks = backend.live('click');
      expect(clicks.length, greaterThanOrEqualTo(240));
      for (var i = 0; i < clicks.length; i++) {
        // Exact to floating point: times are multiplied, never accumulated.
        expect(clicks[i].at, closeTo(0.1 + i * 0.5, 1e-9));
      }
      expect(scheduler.lateSteps, 0);
    });

    test('a timer 90 ms late still queues clicks at the right time', () {
      final seq = RhythmBuilder.build(meter: Meters.fourFour, bpm: 120);
      scheduler.start(seq, startAt: 0.1);
      run(10, tick: 0.025, jitter: 0.09);
      final clicks = backend.live('click');
      for (var i = 0; i < clicks.length; i++) {
        expect(clicks[i].at, closeTo(0.1 + i * 0.5, 1e-9));
      }
      expect(scheduler.lateSteps, 0);
      expect(scheduler.minLeadSec, greaterThan(0));
    });

    test('sam is accented in every cycle of teental', () {
      final seq = RhythmBuilder.build(meter: Taals.teental, bpm: 120);
      scheduler.start(seq, startAt: 0);
      run(40);
      final sam = backend.live(RhythmBuilder.clickSam);
      expect(sam.length, greaterThanOrEqualTo(2));
      for (var i = 1; i < sam.length; i++) {
        expect(sam[i].at - sam[i - 1].at, closeTo(16 * 0.5, 1e-9));
      }
    });

    test('count-in plays first, then the cycle with no gap', () {
      final seq = RhythmBuilder.build(
        meter: Meters.fourFour,
        bpm: 120,
        countInBeats: 4,
      );
      scheduler.start(seq, startAt: 0);
      run(6);
      final c = backend.live('click');
      expect(c[0].id, RhythmBuilder.clickSam);
      expect(c[4].id, RhythmBuilder.clickSam);
      expect(c[4].at, closeTo(2.0, 1e-9));
      expect(c[5].at - c[4].at, closeTo(0.5, 1e-9));
    });

    test('changing tempo keeps the position and re-queues cleanly', () {
      scheduler.start(
        RhythmBuilder.build(meter: Meters.fourFour, bpm: 120),
        startAt: 0,
      );
      run(2.1);
      scheduler.update(RhythmBuilder.build(meter: Meters.fourFour, bpm: 60));
      run(6);
      final c = backend.live('click');
      // No two clicks closer than the fastest interval, none lost in a gap.
      for (var i = 1; i < c.length; i++) {
        final gap = c[i].at - c[i - 1].at;
        expect(gap, anyOf(closeTo(0.5, 1e-9), closeTo(1.0, 1e-9)));
      }
      // Beat position continued: accents stay four beats apart.
      final sam = backend.live(RhythmBuilder.clickSam);
      expect(sam[1].at - sam[0].at, closeTo(2.0, 1e-9));
    });

    test('a meter change restarts on beat one', () {
      scheduler.start(
        RhythmBuilder.build(meter: Meters.fourFour, bpm: 120),
        startAt: 0,
      );
      run(1.3);
      scheduler.update(
        RhythmBuilder.build(meter: Meters.threeFour, bpm: 120),
        keepPosition: false,
      );
      run(4);
      final c = backend.live('click');
      final after = c.where((s) => s.at > 1.2).toList();
      expect(after.first.id, RhythmBuilder.clickSam);
    });

    test('positionAt reports the beat being heard', () {
      scheduler.start(
        RhythmBuilder.build(meter: Taals.teental, bpm: 120),
        startAt: 0,
      );
      run(3.2);
      backend.clock = 3.2;
      expect(scheduler.positionAt(3.2)!.step.beat, 6);
      expect(scheduler.positionAt(0.1)!.step.beat, 0);
    });

    test('stop cancels what is queued', () {
      scheduler.start(
        RhythmBuilder.build(meter: Meters.fourFour, bpm: 120),
        startAt: 0.2,
      );
      scheduler.stop();
      expect(backend.live(), isEmpty);
    });
  });
}
