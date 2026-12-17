import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'audio_backend.dart';

AudioBackend createPlatformAudioBackend() => WebAudioBackend();

/// Web Audio. Every sound is queued with `source.start(when)` on the
/// context's own clock; nothing here depends on a Dart timer being on time.
class WebAudioBackend implements AudioBackend {
  web.AudioContext? _ctx;
  web.GainNode? _master;
  final Map<String, web.AudioBuffer> _buffers = <String, web.AudioBuffer>{};

  @override
  String get name => 'Web Audio';

  @override
  bool get isReady => _ctx != null;

  @override
  Future<bool> init() async {
    var ctx = _ctx;
    if (ctx == null) {
      try {
        ctx = web.AudioContext(
          web.AudioContextOptions(latencyHint: 'interactive'.toJS),
        );
      } catch (_) {
        return false;
      }
      _ctx = ctx;
      // A gentle limiter on the master bus: a strum over a click over a
      // tanpura must not clip.
      final comp = ctx.createDynamicsCompressor()
        ..threshold.value = -10
        ..knee.value = 12
        ..ratio.value = 6
        ..attack.value = 0.003
        ..release.value = 0.2;
      final master = ctx.createGain()..gain.value = 0.9;
      master.connect(comp);
      comp.connect(ctx.destination);
      _master = master;
    }
    if (ctx.state == 'suspended') {
      try {
        await ctx.resume().toDart;
      } catch (_) {}
    }
    return ctx.state == 'running';
  }

  @override
  double get now => _ctx?.currentTime ?? 0;

  // Generous: a Flutter frame on a busy page can hold the main thread for
  // 50 ms or more, and the lookahead has to outlast that. In a background tab
  // browsers slow timers down (to one a second), so look much further ahead.
  @override
  double get lookaheadSec => web.document.hidden ? 2.5 : 0.4;

  @override
  double get outputLatencySec {
    final ctx = _ctx;
    if (ctx == null) return 0;
    // Safari has no outputLatency: read both properties defensively.
    double read(String name) {
      final v = (ctx as JSObject).getProperty<JSAny?>(name.toJS);
      return v.isA<JSNumber>() ? (v as JSNumber).toDartDouble : 0;
    }

    final total = read('outputLatency') + read('baseLatency');
    return total.isFinite ? total : 0;
  }

  @override
  Future<void> loadBuffer(String id, Float32List pcm, int sampleRate) async {
    final ctx = _ctx;
    if (ctx == null) return;
    final buffer = ctx.createBuffer(1, pcm.length, sampleRate);
    buffer.copyToChannel(pcm.toJS, 0);
    _buffers[id] = buffer;
  }

  @override
  bool hasBuffer(String id) => _buffers.containsKey(id);

  @override
  Future<void> unloadBuffer(String id) async => _buffers.remove(id);

  @override
  Object? schedule(String id, double at, double gain) {
    final ctx = _ctx;
    final buffer = _buffers[id];
    final master = _master;
    if (ctx == null || buffer == null || master == null) return null;
    final source = ctx.createBufferSource()..buffer = buffer;
    final g = ctx.createGain()..gain.value = gain;
    source.connect(g);
    g.connect(master);
    source.start(at < ctx.currentTime ? 0 : at);
    source.onended = (web.Event _) {
      source.disconnect();
      g.disconnect();
    }.toJS;
    return source;
  }

  @override
  void cancel(Object handle) {
    final source = handle as web.AudioBufferSourceNode;
    try {
      source.stop();
    } catch (_) {}
  }

  @override
  Object? startLoop(String id, double gain, {double fadeInSec = 0.3}) {
    final ctx = _ctx;
    final buffer = _buffers[id];
    final master = _master;
    if (ctx == null || buffer == null || master == null) return null;
    final source = ctx.createBufferSource()
      ..buffer = buffer
      ..loop = true;
    final g = ctx.createGain();
    g.gain.setValueAtTime(0, ctx.currentTime);
    g.gain.linearRampToValueAtTime(gain, ctx.currentTime + fadeInSec);
    source.connect(g);
    g.connect(master);
    source.start();
    return _Loop(source, g);
  }

  @override
  void setLoopGain(Object loop, double gain, {double rampSec = 0.05}) {
    final l = loop as _Loop;
    final t = _ctx!.currentTime;
    l.gain.gain.cancelScheduledValues(t);
    l.gain.gain.setValueAtTime(l.gain.gain.value, t);
    l.gain.gain.linearRampToValueAtTime(gain, t + rampSec);
  }

  @override
  void stopLoop(Object loop, {double fadeOutSec = 0.4}) {
    final l = loop as _Loop;
    final t = _ctx!.currentTime;
    l.gain.gain.cancelScheduledValues(t);
    l.gain.gain.setValueAtTime(l.gain.gain.value, t);
    l.gain.gain.linearRampToValueAtTime(0, t + fadeOutSec);
    l.source.stop(t + fadeOutSec + 0.02);
  }

  @override
  Future<void> dispose() async {
    final ctx = _ctx;
    _ctx = null;
    _buffers.clear();
    if (ctx != null) {
      try {
        await ctx.close().toDart;
      } catch (_) {}
    }
  }
}

class _Loop {
  _Loop(this.source, this.gain);
  final web.AudioBufferSourceNode source;
  final web.GainNode gain;
}
