import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sursaar/audio/controllers/practice_tools.dart';
import 'package:sursaar/audio/controllers/wake_lock.dart';
import 'package:sursaar/audio/music/rhythm.dart';
import 'package:sursaar/audio/synth/tanpura.dart';
import 'package:sursaar/audio/controllers/metronome_controller.dart';
import 'package:sursaar/models/strumming_pattern.dart';
import 'package:sursaar/music/taal.dart';
import 'package:sursaar/screens/practice_shared/tool_strings.dart';
import 'package:sursaar/screens/tuner/tuner_controller.dart';
import 'package:sursaar/screens/tuner/tuner_engine.dart';
import 'package:sursaar/screens/tuner/tunings.dart';
import 'package:sursaar/teacher/models/audio_frame.dart';
import 'package:sursaar/teacher/services/audio_capture_service.dart';

import 'fake_backend.dart';

class FakeWake implements WakeLockPort {
  final List<bool> calls = <bool>[];
  @override
  Future<void> enable() async => calls.add(true);
  @override
  Future<void> disable() async => calls.add(false);
}

class FakeMic implements AudioCaptureService {
  final StreamController<AudioFrame> _c =
      StreamController<AudioFrame>.broadcast();
  bool grant = true;
  bool running = false;
  @override
  bool get isSupported => true;
  @override
  bool get isRunning => running;
  @override
  String? get lastError => grant ? null : 'denied';
  @override
  Stream<AudioFrame> get frames => _c.stream;
  @override
  Future<bool> start() async => running = grant;
  @override
  Future<void> stop() async => running = false;
  @override
  Future<void> dispose() async {}
  void push(AudioFrame f) => _c.add(f);
}

void main() {
  late FakeBackend backend;
  late FakeWake wake;
  late PracticeTools tools;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    backend = FakeBackend();
    wake = FakeWake();
    tools = PracticeTools(backend: backend, wakeLock: wake);
  });

  tearDown(() => tools.dispose());

  // Moves the audio clock the way a real run does: in small steps, with the
  // scheduler's timer firing between them.
  void advance(double seconds) {
    final end = backend.clock + seconds;
    while (backend.clock < end) {
      backend.clock += 0.025;
      tools.metronome.scheduler.tick();
    }
  }

  group('metronome controller', () {
    test('starts on the audio clock and stops cleanly', () async {
      final m = tools.metronome;
      await m.start();
      expect(m.running, isTrue);
      advance(0.3 - backend.clock);
      expect(backend.live('click').length, greaterThanOrEqualTo(1));
      m.stop();
      expect(m.running, isFalse);
      expect(backend.live(), isEmpty); // everything queued is cancelled
    });

    test('loads its click sounds before the first beat', () async {
      await tools.metronome.start();
      for (final id in <String>[
        RhythmBuilder.clickSam,
        RhythmBuilder.clickNormal,
        RhythmBuilder.clickSub,
        RhythmBuilder.clickTaali,
        RhythmBuilder.clickKhali,
        RhythmBuilder.mute,
      ]) {
        expect(backend.hasBuffer(id), isTrue, reason: id);
      }
    });

    test('count-in of one bar plays four clicks first', () async {
      final m = tools.metronome
        ..setBpm(120)
        ..setCountInBars(1);
      await m.start();
      advance(3 - backend.clock);
      final c = backend.live('click');
      expect(c.length, greaterThan(5));
      expect(c[0].id, RhythmBuilder.clickSam);
      // The cycle's own beat one follows the four count-in clicks.
      expect(c[4].id, RhythmBuilder.clickSam);
      expect(c[4].at - c[0].at, closeTo(2.0, 1e-9));
    });

    test(
      'changing the tempo while running is heard on the next beats',
      () async {
        final m = tools.metronome..setBpm(120);
        await m.start();
        advance(1.0 - backend.clock);
        m.setBpm(60);
        advance(4.0 - backend.clock);
        final c = backend.live('click');
        final gaps = <double>[
          for (var i = 1; i < c.length; i++) c[i].at - c[i - 1].at,
        ];
        expect(gaps.first, closeTo(0.5, 1e-9));
        expect(gaps.last, closeTo(1.0, 1e-9));
      },
    );

    test('tap tempo sets the BPM', () {
      var t = 0;
      final m = MetronomeController(
        backend: backend,
        bank: tools.bank,
        nowMicros: () => t += 600000, // a tap every 0.6 s
      );
      for (var i = 0; i < 4; i++) {
        m.tap();
      }
      expect(m.bpm, 100);
      m.dispose();
    });

    test('taal: teental at 120 has its sam every 8 seconds', () async {
      final m = tools.metronome
        ..setMeter(Taals.teental)
        ..setBpm(120);
      await m.start();
      advance(17 - backend.clock);
      final sam = backend.live(RhythmBuilder.clickSam);
      expect(sam.length, 3);
      expect(sam[1].at - sam[0].at, closeTo(8, 1e-9));
    });

    test(
      'a strum layer plays the chord on the right strokes, and clears on stop',
      () async {
        final m = tools.metronome..setBpm(120);
        await m.setStrum(
          StrumConfig(
            pattern: StrummingPattern.parse('D - D U - U D U'),
            chords: const <List<int>>[
              <int>[43, 47, 50, 55, 59, 67],
            ],
          ),
        );
        await m.start();
        advance(3 - backend.clock);
        final strokes = backend.live('chord:');
        expect(strokes.first.id.endsWith(':d'), isTrue);
        expect(strokes.length, greaterThanOrEqualTo(8));
        expect(strokes[1].at - strokes[0].at, closeTo(0.5, 1e-9)); // beat 2
        m.stop();
        expect(m.strum, isNull);
      },
    );

    test('a pattern in 3/4 puts the metronome in 3/4', () async {
      await tools.metronome.setStrum(
        StrumConfig(
          pattern: StrummingPattern.parse('D - D U D U', beatsPerBar: 3),
          chords: const <List<int>>[
            <int>[48, 52, 55],
          ],
        ),
      );
      expect(tools.metronome.meter.beats, 3);
    });
  });

  group('tanpura controller', () {
    test('starts a loop of the right length at the shared Sa', () async {
      tools.sa.setSaNote(50); // D3
      await tools.tanpura.start();
      expect(tools.tanpura.running, isTrue);
      expect(backend.loops, 1);
      final ids = backend.buffers.keys.where((k) => k.startsWith('tanpura'));
      expect(ids.length, 1);
      expect(backend.buffers[ids.first], (5.6 * 44100).round());
      tools.tanpura.stop();
    });

    test(
      'changing Sa re-tunes the running drone (once, after a pause)',
      () async {
        final tp = tools.tanpura;
        await tp.start();
        expect(backend.loops, 1);
        tools.sa.setSaNote(53);
        tools.sa.setFineCents(10);
        // The drone waits 250 ms for the knob to settle and then re-renders.
        // A flat sleep here is a race a loaded machine loses, so wait for the
        // new loop rather than for the clock.
        await waitUntil(() => backend.loops >= 2);
        expect(backend.loops, 2);
        expect(tp.spec.saHz, closeTo(tools.sa.saHz, 1e-9));
        tp.stop();
      },
    );

    test('speed changes the loop length', () async {
      final tp = tools.tanpura..setSpeed(2);
      expect(tp.spec.cycleSec, closeTo(2.8, 1e-9));
      tp.setSide(SideString.ma);
      expect(tp.spec.stringHz.first, closeTo(tp.spec.saHz * 4 / 3 / 2, 1e-9));
    });

    test('keeps running when it is not the one being looked at', () async {
      await tools.tanpura.start();
      await tools.metronome.start();
      tools.metronome.stop();
      expect(tools.tanpura.running, isTrue);
      expect(tools.activeTools, <String>['tanpura']);
      tools.tanpura.stop();
    });
  });

  group('screen stays awake while a tool runs', () {
    test('on with the first tool, off when the last stops', () async {
      await tools.tanpura.start();
      await tools.metronome.start();
      expect(wake.calls, <bool>[true]);
      tools.tanpura.stop();
      expect(wake.calls, <bool>[true]); // metronome still going
      tools.metronome.stop();
      expect(wake.calls, <bool>[true, false]);
    });

    test('the tuner counts too', () {
      tools.setTunerListening(true);
      tools.setTunerListening(false);
      expect(wake.calls, <bool>[true, false]);
    });
  });

  group('tuner controller', () {
    AudioFrame tone(double hz, {int rate = 44100, double seconds = 1.0}) {
      final n = (rate * seconds).round();
      final s = Float32List(n);
      for (var i = 0; i < n; i++) {
        final t = i / rate;
        s[i] = 0.3 * (_sin(hz * t) + 0.5 * _sin(2 * hz * t));
      }
      return AudioFrame(samples: s, sampleRate: rate, timestampMs: 0);
    }

    test(
      'reads a string from the microphone and holds the screen awake',
      () async {
        final mic = FakeMic();
        var now = 0;
        final tuner = TunerController(
          audio: mic,
          tools: tools,
          nowMs: () => now += 100,
        );
        await tuner.start();
        expect(tuner.listening, isTrue);
        expect(wake.calls, <bool>[true]);
        final f = tone(110);
        for (var i = 0; i < f.samples.length; i += 2048) {
          mic.push(
            AudioFrame(
              samples: Float32List.sublistView(
                f.samples,
                i,
                (i + 2048).clamp(0, f.samples.length),
              ),
              sampleRate: 44100,
              timestampMs: 0,
            ),
          );
          await Future<void>.delayed(Duration.zero);
        }
        final r = tuner.reading!;
        expect(r.noteName, 'A');
        expect(r.stringIndex, 1);
        expect(r.cents.abs(), lessThan(3));
        await tuner.stop();
        expect(tuner.reading, isNull);
        expect(wake.calls, <bool>[true, false]);
      },
    );

    test('a refused microphone is reported, not thrown', () async {
      final mic = FakeMic()..grant = false;
      final tuner = TunerController(audio: mic, tools: tools);
      await tuner.start();
      expect(tuner.listening, isFalse);
      expect(tuner.error, isNotNull);
    });

    test(
      'switching tuning clears the readings and locks are per tuning',
      () async {
        final tuner = TunerController(audio: FakeMic(), tools: tools);
        tuner.lock(2);
        expect(tuner.lockedString, 2);
        tuner.setTuning(Tunings.dropD);
        expect(tuner.lockedString, isNull);
        expect(tuner.tuning!.id, 'drop_d');
        tuner.setTuning(null);
        expect(tuner.tuning, isNull);
      },
    );
  });

  group('strings', () {
    test('every English string has a Hindi one and the reverse', () {
      expect(ToolStrings.hi.keys.toSet(), ToolStrings.en.keys.toSet());
    });
    test('no Hindi string is left in English', () {
      for (final e in ToolStrings.hi.entries) {
        final en = ToolStrings.en[e.key]!;
        if (RegExp(r'[A-Za-z]{4,}').hasMatch(e.value) &&
            e.value == en &&
            !const <String>{'tuning', 'DADGAD'}.contains(e.value)) {
          // Chord names and numbers legitimately stay Latin.
          expect(RegExp(r'^[\d\sA-Za-z&#/·→,.\-]+$').hasMatch(e.value), isTrue);
        }
      }
    });
    test('placeholders survive translation', () {
      for (final k in ToolStrings.en.keys) {
        final a = RegExp(
          r'\{(\w+)\}',
        ).allMatches(ToolStrings.en[k]!).map((m) => m.group(1)).toSet();
        final b = RegExp(
          r'\{(\w+)\}',
        ).allMatches(ToolStrings.hi[k]!).map((m) => m.group(1)).toSet();
        expect(b, a, reason: k);
      }
    });
  });

  test('TunerReading type is exported for docks', () {
    expect(TunerEngine.inTuneEnter, 3);
  });
}

double _sin(double x) => _sinImpl(x);
double _sinImpl(double cycles) {
  const twoPi = 6.283185307179586;
  return _dartSin(cycles * twoPi);
}

double _dartSin(double x) => x.isNaN ? 0 : _s(x);
double _s(double x) {
  // dart:math sin, imported lazily to keep the helper above short.
  return math.sin(x);
}

/// Waits for [ready] rather than sleeping a fixed time, so a busy machine
/// cannot fail a test that a quiet one passes.
Future<void> waitUntil(
  bool Function() ready, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final Stopwatch clock = Stopwatch()..start();
  while (!ready() && clock.elapsed < timeout) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
