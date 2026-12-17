import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

import '../synth/wav.dart';
import 'audio_backend.dart';

AudioBackend createPlatformAudioBackend() => NativeAudioBackend();

/// Android, iOS and desktop through SoLoud (miniaudio under it).
///
/// `playScheduled` pins a sound to the engine's own mix clock, so a click
/// lands on the exact sample whatever the Dart isolate is doing.
class NativeAudioBackend implements AudioBackend {
  final Map<String, AudioSource> _sources = <String, AudioSource>{};
  bool _ready = false;

  @override
  String get name => 'SoLoud';

  @override
  bool get isReady => _ready;

  @override
  Future<bool> init() async {
    if (_ready) return true;
    try {
      await SoLoud.instance.init(
        sampleRate: 44100,
        bufferSize: 512,
        channels: Channels.mono,
      );
      _ready = true;
    } catch (_) {
      _ready = SoLoud.instance.isInitialized;
    }
    return _ready;
  }

  @override
  double get now =>
      _ready ? SoLoud.instance.getEngineTime().inMicroseconds / 1e6 : 0;

  @override
  double get lookaheadSec => 0.3;

  @override
  double get outputLatencySec {
    if (!_ready) return 0;
    return (SoLoud.instance.getOutputLatency() +
                SoLoud.instance.getHardwareOutputLatency())
            .inMicroseconds /
        1e6;
  }

  @override
  Future<void> loadBuffer(String id, Float32List pcm, int sampleRate) async {
    if (!_ready) return;
    final old = _sources.remove(id);
    final source = await SoLoud.instance.loadMem(
      '$id.wav',
      Wav.encode(pcm, sampleRate),
    );
    _sources[id] = source;
    if (old != null) {
      // Let any voice still playing the old buffer finish first.
      Future<void>.delayed(const Duration(seconds: 12), () {
        SoLoud.instance.disposeSource(old);
      });
    }
  }

  @override
  bool hasBuffer(String id) => _sources.containsKey(id);

  @override
  Future<void> unloadBuffer(String id) async {
    final source = _sources.remove(id);
    if (source != null) await SoLoud.instance.disposeSource(source);
  }

  @override
  Object? schedule(String id, double at, double gain) {
    final source = _sources[id];
    if (!_ready || source == null) return null;
    return SoLoud.instance.playScheduled(
      source,
      Duration(microseconds: (at * 1e6).round()),
      volume: gain,
    );
  }

  @override
  void cancel(Object handle) {
    try {
      SoLoud.instance.stop(handle as SoundHandle);
    } catch (_) {}
  }

  @override
  Object? startLoop(String id, double gain, {double fadeInSec = 0.3}) {
    final source = _sources[id];
    if (!_ready || source == null) return null;
    final handle = SoLoud.instance.play(source, volume: 0, looping: true);
    SoLoud.instance.fadeVolume(
      handle,
      gain,
      Duration(milliseconds: (fadeInSec * 1000).round()),
    );
    return handle;
  }

  @override
  void setLoopGain(Object loop, double gain, {double rampSec = 0.05}) {
    SoLoud.instance.fadeVolume(
      loop as SoundHandle,
      gain,
      Duration(milliseconds: (rampSec * 1000).round()),
    );
  }

  @override
  void stopLoop(Object loop, {double fadeOutSec = 0.4}) {
    final handle = loop as SoundHandle;
    SoLoud.instance.fadeVolume(
      handle,
      0,
      Duration(milliseconds: (fadeOutSec * 1000).round()),
    );
    SoLoud.instance.scheduleStop(
      handle,
      Duration(milliseconds: (fadeOutSec * 1000).round() + 30),
    );
  }

  @override
  Future<void> dispose() async {
    for (final source in _sources.values) {
      await SoLoud.instance.disposeSource(source);
    }
    _sources.clear();
    if (_ready) SoLoud.instance.deinit();
    _ready = false;
  }
}
