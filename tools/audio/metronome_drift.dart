// Measures metronome timing for two minutes at 120 BPM.
//
//   dart run tools/audio/metronome_drift.dart [seconds] [--no-jank]
//
// Three metronomes run side by side in one isolate, under the same load:
//
//  1. the real LookaheadScheduler, queueing clicks on a clock;
//  2. the naive way: a one-shot Timer re-armed from its own callback;
//  3. Timer.periodic(500 ms).
//
// The "audio clock" here is a Stopwatch, which stands in for the sound
// card's clock. So this measures what the *scheduler* adds on top of the
// clock (nothing, if it is right) and what a Timer-driven metronome adds
// (a lot). It cannot measure the sound card itself; see the report notes.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:sursaar/audio/engine/audio_backend.dart';
import 'package:sursaar/audio/engine/lookahead_scheduler.dart';
import 'package:sursaar/audio/music/rhythm.dart';
import 'package:sursaar/music/taal.dart';

class _ClockBackend implements AudioBackend {
  final Stopwatch watch = Stopwatch()..start();
  final List<double> queuedAt = <double>[]; // when the click was queued
  final List<double> soundsAt = <double>[]; // when it was told to sound

  @override
  double get now => watch.elapsedMicroseconds / 1e6;
  @override
  Object? schedule(String id, double at, double gain) {
    if (id == RhythmBuilder.clickSam || id == RhythmBuilder.clickNormal) {
      queuedAt.add(now);
      soundsAt.add(at);
    }
    return Object();
  }

  @override
  void cancel(Object handle) {}
  @override
  String get name => 'stopwatch';
  @override
  Future<bool> init() async => true;
  @override
  bool get isReady => true;
  @override
  double get lookaheadSec => 0.4;
  @override
  double get outputLatencySec => 0;
  @override
  Future<void> loadBuffer(String id, Float32List pcm, int sampleRate) async {}
  @override
  bool hasBuffer(String id) => true;
  @override
  Future<void> unloadBuffer(String id) async {}
  @override
  Object? startLoop(String id, double gain, {double fadeInSec = 0.3}) => null;
  @override
  void setLoopGain(Object loop, double gain, {double rampSec = 0.05}) {}
  @override
  void stopLoop(Object loop, {double fadeOutSec = 0.4}) {}
  @override
  Future<void> dispose() async {}
}

String ms(double s) => (s * 1000).toStringAsFixed(3).padLeft(10);

Future<void> main(List<String> args) async {
  final seconds = args.isNotEmpty ? int.tryParse(args.first) ?? 120 : 120;
  final jank = !args.contains('--no-jank');
  const bpm = 120.0;
  final period = 60 / bpm;

  final backend = _ClockBackend();
  final scheduler = LookaheadScheduler(backend);
  const t0 = 0.5;
  scheduler.start(
    RhythmBuilder.build(meter: Meters.fourFour, bpm: bpm),
    startAt: t0,
  );

  // Naive 1: re-arm a one-shot timer from inside its own callback.
  final chained = <double>[];
  void arm() => Timer(const Duration(milliseconds: 500), () {
    chained.add(backend.now);
    arm();
  });
  arm();
  final chainedStart = backend.now;

  // Naive 2: Timer.periodic.
  final periodic = <double>[];
  final periodicStart = backend.now;
  Timer.periodic(const Duration(milliseconds: 500), (_) {
    periodic.add(backend.now);
  });

  // Load: a 60 ms stall every 3 s and a 150 ms stall every 17 s, the sort
  // of thing a busy frame or a garbage collection does.
  var stalls = 0;
  if (jank) {
    void stall(int ms) {
      final end = backend.watch.elapsedMilliseconds + ms;
      while (backend.watch.elapsedMilliseconds < end) {}
      stalls++;
    }

    Timer.periodic(const Duration(seconds: 3), (_) => stall(60));
    Timer.periodic(const Duration(seconds: 17), (_) => stall(150));
  }

  await Future<void>.delayed(Duration(seconds: seconds));
  scheduler.stop();

  // 1. scheduler: error of every queued time against the ideal grid.
  final n = backend.soundsAt.length;
  var maxGrid = 0.0;
  for (var i = 0; i < n; i++) {
    maxGrid = math.max(
      maxGrid,
      (backend.soundsAt[i] - (t0 + i * period)).abs(),
    );
  }
  var minLead = double.infinity;
  var sumLead = 0.0;
  for (var i = 0; i < n; i++) {
    final lead = backend.soundsAt[i] - backend.queuedAt[i];
    minLead = math.min(minLead, lead);
    sumLead += lead;
  }

  ({double last, double maxErr, double std}) stats(
    List<double> ticks,
    double start,
  ) {
    var maxErr = 0.0;
    var sumSq = 0.0;
    for (var i = 0; i < ticks.length; i++) {
      final e = ticks[i] - (start + (i + 1) * period);
      maxErr = math.max(maxErr, e.abs());
      sumSq += e * e;
    }
    final last = ticks.isEmpty
        ? 0.0
        : ticks.last - (start + ticks.length * period);
    return (last: last, maxErr: maxErr, std: math.sqrt(sumSq / ticks.length));
  }

  final c = stats(chained, chainedStart);
  final p = stats(periodic, periodicStart);

  stdout
    ..writeln(
      'metronome timing: $bpm BPM for $seconds s, '
      '${jank ? '$stalls main-thread stalls injected' : 'no injected stalls'}',
    )
    ..writeln('')
    ..writeln(
      'lookahead scheduler   clicks queued: $n   dropped late: ${scheduler.lateSteps}',
    )
    ..writeln('  worst error vs ideal grid : ${ms(maxGrid)} ms')
    ..writeln(
      '  final error after $seconds s     : ${ms(backend.soundsAt.last - (t0 + (n - 1) * period))} ms',
    )
    ..writeln(
      '  queued ahead of sound: min ${ms(minLead)} ms, mean ${ms(sumLead / n)} ms',
    )
    ..writeln('')
    ..writeln('naive chained Timer   ticks: ${chained.length}')
    ..writeln('  drift after $seconds s     : ${ms(c.last)} ms')
    ..writeln('  worst error / rms     : ${ms(c.maxErr)} / ${ms(c.std)} ms')
    ..writeln('')
    ..writeln('Timer.periodic        ticks: ${periodic.length}')
    ..writeln('  drift after $seconds s     : ${ms(p.last)} ms')
    ..writeln('  worst error / rms     : ${ms(p.maxErr)} / ${ms(p.std)} ms');
  exit(0);
}
