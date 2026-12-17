import 'dart:typed_data';

import 'package:sursaar/audio/engine/audio_backend.dart';

class Scheduled {
  Scheduled(this.id, this.at, this.gain);
  final String id;
  final double at;
  final double gain;
  bool cancelled = false;
}

/// A backend with a clock the test moves by hand.
class FakeBackend implements AudioBackend {
  double clock = 0;
  final List<Scheduled> played = <Scheduled>[];
  final Map<String, int> buffers = <String, int>{};
  int loops = 0;

  @override
  String get name => 'fake';
  @override
  bool get isReady => true;
  @override
  Future<bool> init() async => true;
  @override
  double get now => clock;
  @override
  double get lookaheadSec => 0.4;
  @override
  double get outputLatencySec => 0;
  @override
  Future<void> loadBuffer(String id, Float32List pcm, int sampleRate) async =>
      buffers[id] = pcm.length;
  @override
  bool hasBuffer(String id) => buffers.containsKey(id);
  @override
  Future<void> unloadBuffer(String id) async => buffers.remove(id);
  @override
  Object? schedule(String id, double at, double gain) {
    final s = Scheduled(id, at, gain);
    played.add(s);
    return s;
  }

  @override
  void cancel(Object handle) => (handle as Scheduled).cancelled = true;
  @override
  Object? startLoop(String id, double gain, {double fadeInSec = 0.3}) =>
      ++loops;
  @override
  void setLoopGain(Object loop, double gain, {double rampSec = 0.05}) {}
  @override
  void stopLoop(Object loop, {double fadeOutSec = 0.4}) {}
  @override
  Future<void> dispose() async {}

  List<Scheduled> live([String? prefix]) =>
      played
          .where(
            (s) => !s.cancelled && (prefix == null || s.id.startsWith(prefix)),
          )
          .toList()
        ..sort((a, b) => a.at.compareTo(b.at));
}
