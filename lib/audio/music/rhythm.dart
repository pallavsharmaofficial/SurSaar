import '../../models/strumming_pattern.dart';
import '../../music/taal.dart';

/// One thing to play at a step.
class SoundCue {
  const SoundCue(this.bufferId, this.gain);

  final String bufferId;
  final double gain;
}

/// One grid position of a cycle.
class RhythmStep {
  const RhythmStep({
    required this.beat,
    required this.sub,
    this.cues = const <SoundCue>[],
    this.slot = -1,
    this.bar = 0,
  });

  /// Beat within the cycle (0-based). -1 for count-in steps.
  final int beat;

  /// Subdivision within the beat (0 = on the beat).
  final int sub;
  final List<SoundCue> cues;

  /// Pattern slot (eighth-note) when a strumming pattern is attached.
  final int slot;

  /// Which bar of the cycle this step is in (a progression has one chord
  /// per bar).
  final int bar;
}

/// A repeating cycle with an optional count-in, on an even step grid.
class RhythmSequence {
  const RhythmSequence({
    required this.stepSec,
    required this.cycle,
    required this.stepsPerBeat,
    this.countIn = const <RhythmStep>[],
    this.beatsPerCycle = 0,
  });

  final double stepSec;
  final List<RhythmStep> cycle;
  final List<RhythmStep> countIn;
  final int stepsPerBeat;
  final int beatsPerCycle;

  /// Step at absolute index [n]: count-in first, then the cycle forever.
  RhythmStep stepAt(int n) => n < countIn.length
      ? countIn[n]
      : cycle[(n - countIn.length) % cycle.length];

  bool isCountIn(int n) => n < countIn.length;

  /// Index inside the cycle for absolute step [n] (0 during the count-in).
  int cycleIndex(int n) =>
      n < countIn.length ? 0 : (n - countIn.length) % cycle.length;
}

/// Pattern and chords to play on top of the click.
class StrumLayer {
  const StrumLayer({
    required this.pattern,
    required this.chordIds,
    this.gain = 0.9,
  });

  final StrummingPattern pattern;

  /// One buffer prefix per bar, cycled (`chord:G`, `chord:C` ...). The
  /// strokes are looked up as `<prefix>:d` and `<prefix>:u`.
  final List<String> chordIds;
  final double gain;
}

int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

class RhythmBuilder {
  const RhythmBuilder._();

  static const String clickSam = 'click.sam';
  static const String clickTaali = 'click.taali';
  static const String clickKhali = 'click.khali';
  static const String clickNormal = 'click.normal';
  static const String clickSub = 'click.sub';
  static const String mute = 'strum.mute';

  static String clickFor(BeatAccent accent) => switch (accent) {
    BeatAccent.strong => clickSam,
    BeatAccent.medium => clickTaali,
    BeatAccent.soft => clickKhali,
    BeatAccent.normal => clickNormal,
  };

  /// Clicks are recorded at these relative levels so a taal's shape (loud
  /// sam, firm taali, light khali) is audible, not only visible.
  static double clickGain(BeatAccent accent) => switch (accent) {
    BeatAccent.strong => 1.0,
    BeatAccent.medium => 0.85,
    BeatAccent.soft => 0.5,
    BeatAccent.normal => 0.65,
  };

  /// Builds the sequence for [meter] at [bpm] (beats or matras per minute).
  ///
  /// [subdivision] is clicks per beat. With a [strum] layer the grid is at
  /// least eighth notes so the pattern's "and" has a step to land on.
  static RhythmSequence build({
    required RhythmCycle meter,
    required double bpm,
    int subdivision = 1,
    int countInBeats = 0,
    double volume = 1,
    bool accents = true,
    bool clickEnabled = true,
    bool subClicks = true,
    StrumLayer? strum,
  }) {
    var spb = subdivision.clamp(1, 4);
    if (strum != null) {
      if (spb == 3) spb = 2;
      if (spb < 2) spb = 2;
    }
    final stepSec = 60.0 / bpm / spb;
    final beats = meter.beats;
    final barSteps = beats * spb;

    var bars = 1;
    if (strum != null) {
      final a = strum.pattern.bars;
      final b = strum.chordIds.isEmpty ? 1 : strum.chordIds.length;
      bars = a * b ~/ _gcd(a, b);
    }

    RhythmStep clickStep(int beat, int sub, {int slot = -1, int bar = 0}) {
      final cues = <SoundCue>[];
      final accent = accents ? meter.accentOf(beat) : BeatAccent.normal;
      if (clickEnabled) {
        if (sub == 0) {
          cues.add(SoundCue(clickFor(accent), clickGain(accent) * volume));
        } else if (subClicks) {
          cues.add(SoundCue(clickSub, 0.4 * volume));
        }
      }
      if (strum != null && slot >= 0) {
        final stroke = strum.pattern.slots[slot % strum.pattern.slots.length];
        final chord = strum.chordIds.isEmpty
            ? ''
            : strum.chordIds[bar % strum.chordIds.length];
        switch (stroke) {
          case StrokeType.down:
            cues.add(SoundCue('$chord:d', strum.gain * volume));
          case StrokeType.up:
            cues.add(SoundCue('$chord:u', strum.gain * volume * 0.85));
          case StrokeType.mute:
            cues.add(SoundCue(mute, strum.gain * volume));
          case StrokeType.rest:
            break;
        }
      }
      return RhythmStep(beat: beat, sub: sub, cues: cues, slot: slot, bar: bar);
    }

    final cycle = <RhythmStep>[];
    for (var bar = 0; bar < bars; bar++) {
      for (var i = 0; i < barSteps; i++) {
        final beat = i ~/ spb;
        final sub = i % spb;
        var slot = -1;
        if (strum != null && (sub * 2) % spb == 0) {
          final patternBar = bar % strum.pattern.bars;
          final slotsPerBar = strum.pattern.slotsPerBar;
          final inBar = beat * 2 + (sub * 2 ~/ spb);
          if (inBar < slotsPerBar) slot = patternBar * slotsPerBar + inBar;
        }
        cycle.add(clickStep(beat, sub, slot: slot, bar: bar));
      }
    }

    final countIn = <RhythmStep>[
      for (var b = 0; b < countInBeats; b++)
        for (var s = 0; s < spb; s++)
          RhythmStep(
            beat: -1,
            sub: s,
            cues: s == 0
                ? <SoundCue>[
                    SoundCue(
                      b == 0 ? clickSam : clickNormal,
                      (b == 0 ? 1.0 : 0.7) * volume,
                    ),
                  ]
                : (subClicks
                      ? <SoundCue>[SoundCue(clickSub, 0.3 * volume)]
                      : const <SoundCue>[]),
          ),
    ];

    return RhythmSequence(
      stepSec: stepSec,
      cycle: cycle,
      countIn: countIn,
      stepsPerBeat: spb,
      beatsPerCycle: beats * bars,
    );
  }
}

/// Tap tempo: the median of recent tap intervals, forgetting after a pause.
class TapTempo {
  TapTempo({this.maxGap = const Duration(milliseconds: 2200), this.window = 6});

  final Duration maxGap;
  final int window;
  final List<int> _times = <int>[];

  /// Registers a tap at [nowUs] (microseconds). Returns BPM once there are
  /// at least two taps, else null.
  double? tap(int nowUs) {
    if (_times.isNotEmpty && nowUs - _times.last > maxGap.inMicroseconds) {
      _times.clear();
    }
    _times.add(nowUs);
    if (_times.length > window + 1) _times.removeAt(0);
    if (_times.length < 2) return null;
    final gaps = <int>[
      for (var i = 1; i < _times.length; i++) _times[i] - _times[i - 1],
    ]..sort();
    final median = gaps.length.isOdd
        ? gaps[gaps.length ~/ 2]
        : (gaps[gaps.length ~/ 2 - 1] + gaps[gaps.length ~/ 2]) ~/ 2;
    return (60e6 / median).clamp(20.0, 400.0);
  }

  void reset() => _times.clear();
}
