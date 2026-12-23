import 'dart:async';

import '../music/rhythm.dart';
import 'audio_backend.dart';

/// The step the listener is hearing.
class StepPosition {
  const StepPosition({
    required this.absolute,
    required this.step,
    required this.inCountIn,
  });

  final int absolute;
  final RhythmStep step;
  final bool inCountIn;
}

/// Schedules a [RhythmSequence] on the audio clock a little ahead of time.
///
/// A [Timer] fires every [interval] (coarse, and allowed to be late), looks at
/// the audio clock and queues every step due within the next [lookahead]
/// seconds *at its exact time*. A timer that is 40 ms late still queues the
/// click for the right instant, because the time comes from
/// `anchor + n * stepSec` and not from when the timer fired. Times are
/// multiplied, never accumulated, so no rounding error builds up.
class LookaheadScheduler {
  LookaheadScheduler(
    this.backend, {
    this.lookaheadOverride,
    this.interval = const Duration(milliseconds: 25),
    this.timerFactory = _defaultTimer,
  });

  final AudioBackend backend;

  /// Fixed lookahead in seconds; by default the backend's own, which the web
  /// backend lengthens while the tab is in the background (browsers slow
  /// timers there).
  final double? lookaheadOverride;
  double get lookahead => lookaheadOverride ?? backend.lookaheadSec;
  final Duration interval;
  final Timer Function(Duration, void Function(Timer)) timerFactory;

  static Timer _defaultTimer(Duration d, void Function(Timer) f) =>
      Timer.periodic(d, f);

  /// A step at least this far in the future is still safe to re-plan.
  static const double replanGuardSec = 0.03;

  /// A step this overdue is skipped instead of being played late.
  static const double lateToleranceSec = 0.025;

  Timer? _timer;
  final List<_Timeline> _timelines = <_Timeline>[];
  int _nextN = 0;
  final List<_Scheduled> _log = <_Scheduled>[];

  /// Steps that were due before the timer reached them and were dropped
  /// rather than played late in a burst.
  int lateSteps = 0;

  /// Steps queued so far.
  int scheduledSteps = 0;

  /// Smallest margin between a step being queued and it sounding.
  double minLeadSec = double.infinity;

  /// Called for each step as it is queued: `(time, step)`.
  void Function(double time, RhythmStep step)? onScheduled;

  bool get running => _timer != null;
  RhythmSequence? get sequence =>
      _timelines.isEmpty ? null : _timelines.last.seq;

  _Timeline get _current => _timelines.last;

  /// Audio-clock time of step [n] on the current timeline.
  double timeOf(int n) =>
      _current.anchorTime + (n - _current.anchorN) * _current.seq.stepSec;

  /// Starts at [startAt] (audio-clock seconds); default a moment from now.
  void start(RhythmSequence sequence, {double? startAt}) {
    stop();
    _timelines.add(_Timeline(sequence, startAt ?? (backend.now + 0.08), 0));
    _nextN = 0;
    lateSteps = 0;
    scheduledSteps = 0;
    minLeadSec = double.infinity;
    _timer = timerFactory(interval, (_) => tick());
    tick();
  }

  /// Swaps in [sequence] at the next step boundary that is still ahead.
  ///
  /// With [keepPosition] (a tempo or sound change) the new sequence carries
  /// on from the same place in its cycle; otherwise (a meter change) it
  /// restarts on beat one. Sound already queued beyond the boundary is
  /// cancelled and queued again, so a change is heard within tens of
  /// milliseconds even though the lookahead is several hundred.
  void update(RhythmSequence sequence, {bool keepPosition = true}) {
    if (!running || _timelines.isEmpty) return;
    final old = _current;
    final now = backend.now;

    var boundary = _nextN;
    var boundaryTime = timeOf(boundary);
    for (final s in _log) {
      if (s.n >= 0 && s.time > now + replanGuardSec) {
        boundary = s.n;
        boundaryTime = s.time;
        break;
      }
    }
    for (final s in _log) {
      if (s.n >= boundary || s.time >= boundaryTime) {
        for (final h in s.handles) {
          backend.cancel(h);
        }
      }
    }
    _log.removeWhere((s) => s.time >= boundaryTime);
    for (final s in _log) {
      s.n = -1; // coordinates of an older timeline: never a boundary again
    }

    final sameShape = sequence.cycle.length == old.seq.cycle.length;
    int newN;
    if (old.seq.isCountIn(boundary) && sequence.countIn.isNotEmpty) {
      newN = boundary.clamp(0, sequence.countIn.length - 1);
    } else if (keepPosition && sameShape) {
      newN = sequence.countIn.length + old.seq.cycleIndex(boundary);
    } else {
      newN = sequence.countIn.length;
    }
    _timelines.add(_Timeline(sequence, boundaryTime, newN));
    if (_timelines.length > 6) _timelines.removeAt(0);
    _nextN = newN;
    tick();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    for (final s in _log) {
      for (final h in s.handles) {
        backend.cancel(h);
      }
    }
    _log.clear();
    _timelines.clear();
  }

  /// Queues everything due inside the lookahead window. Public so the tests
  /// and the drift tool can drive it with a fake clock.
  void tick() {
    if (_timelines.isEmpty) return;
    final seq = _current.seq;
    final now = backend.now;
    final horizon = now + lookahead;
    while (timeOf(_nextN) < horizon) {
      final n = _nextN;
      final time = timeOf(n);
      final step = seq.stepAt(n);
      final lead = time - now;
      if (lead < -lateToleranceSec) {
        lateSteps++;
      } else {
        if (lead < minLeadSec) minLeadSec = lead;
        final handles = <Object>[];
        for (final cue in step.cues) {
          final h = backend.schedule(cue.bufferId, time, cue.gain);
          if (h != null) handles.add(h);
        }
        _log.add(_Scheduled(n, time, handles));
        scheduledSteps++;
        onScheduled?.call(time, step);
      }
      _nextN++;
    }
    _log.removeWhere((s) => s.time < now - 2);
  }

  /// The step sounding at audio-clock time [at]; by default now, less the
  /// output latency, so the display matches what is heard.
  StepPosition? positionAt([double? at]) {
    if (!running || _timelines.isEmpty) return null;
    final t = at ?? (backend.now - backend.outputLatencySec);
    var timeline = _timelines.first;
    for (final tl in _timelines) {
      if (tl.anchorTime <= t) timeline = tl;
    }
    if (t < timeline.anchorTime) return null;
    final n =
        timeline.anchorN +
        ((t - timeline.anchorTime) / timeline.seq.stepSec).floor();
    if (n < 0) return null;
    return StepPosition(
      absolute: n,
      step: timeline.seq.stepAt(n),
      inCountIn: timeline.seq.isCountIn(n),
    );
  }
}

class _Timeline {
  _Timeline(this.seq, this.anchorTime, this.anchorN);
  final RhythmSequence seq;
  final double anchorTime;
  final int anchorN;
}

class _Scheduled {
  _Scheduled(this.n, this.time, this.handles);
  int n;
  final double time;
  final List<Object> handles;
}
