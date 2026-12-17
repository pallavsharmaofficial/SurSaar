import 'dart:typed_data';

/// What the practice tools need from a sound card.
///
/// Both implementations are driven by the audio hardware's own clock, never
/// by a Dart [Timer]: a click is handed over *with the time it must sound*,
/// ahead of time, so a late timer cannot move it.
///
/// * web: Web Audio (`AudioContext.currentTime`)
/// * Android / iOS / desktop: SoLoud (`getEngineTime`, `playScheduled`)
abstract class AudioBackend {
  String get name;

  /// Creates the audio device. On the web this must run inside a user
  /// gesture (a tap) or the browser keeps the context suspended.
  Future<bool> init();

  bool get isReady;

  /// The audio clock in seconds. Monotonic, advances with the hardware.
  double get now;

  /// How far ahead the scheduler may safely queue sound.
  double get lookaheadSec;

  /// Output latency in seconds, so a beat indicator can be drawn when the
  /// click is *heard* rather than when it was queued.
  double get outputLatencySec;

  /// Stores mono PCM under [id], replacing any earlier buffer with that id.
  Future<void> loadBuffer(String id, Float32List pcm, int sampleRate);

  bool hasBuffer(String id);

  Future<void> unloadBuffer(String id);

  /// Plays buffer [id] at audio-clock time [at] (seconds). A time in the
  /// past plays immediately. Returns a handle for [cancel].
  Object? schedule(String id, double at, double gain);

  /// Cancels a scheduled sound that has not finished.
  void cancel(Object handle);

  /// Starts a seamless loop of buffer [id]. Returns its handle.
  Object? startLoop(String id, double gain, {double fadeInSec = 0.3});

  void setLoopGain(Object loop, double gain, {double rampSec = 0.05});

  void stopLoop(Object loop, {double fadeOutSec = 0.4});

  Future<void> dispose();
}
