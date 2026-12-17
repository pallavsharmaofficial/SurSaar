import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine/audio_backend.dart';
import '../engine/sound_bank.dart';
import '../synth/karplus_strong.dart';
import '../synth/tanpura.dart';
import 'sa_controller.dart';

/// A tanpura drone at the shared Sa.
///
/// Follows [SaController]: change Sa anywhere and the drone re-tunes, through
/// a short cross-fade so there is no click. Lives for the whole session, so
/// it goes on playing while the player moves around the app.
class TanpuraController extends ChangeNotifier {
  TanpuraController({
    required this.backend,
    required this.bank,
    required this.sa,
    this.retuneDelay = const Duration(milliseconds: 250),
  }) {
    sa.addListener(_onSa);
  }

  final AudioBackend backend;
  final SoundBank bank;
  final SaController sa;
  final Duration retuneDelay;

  SideString _side = SideString.pa;
  double _speed = 1;
  double _jawari = 0.6;
  double _volume = 0.7;
  bool _running = false;
  bool _rendering = false;
  Object? _loop;
  int _generation = 0;
  Timer? _debounce;
  double _renderedSaHz = 0;

  /// How long the last render took (ms), for the performance report.
  int lastRenderMs = 0;

  bool get running => _running;
  bool get rendering => _rendering;
  SideString get side => _side;

  /// 0.5 (slow, 11 s per round) to 2 (brisk, 2.8 s).
  double get speed => _speed;
  double get jawari => _jawari;
  double get volume => _volume;

  static const double baseCycleSec = 5.6;

  TanpuraSpec get spec => TanpuraSpec(
    saHz: sa.saHz,
    side: _side,
    cycleSec: baseCycleSec / _speed,
    jawari: _jawari,
  );

  void setSide(SideString value) {
    if (value == _side) return;
    _side = value;
    _retune();
    notifyListeners();
  }

  void setSpeed(double value) {
    _speed = value.clamp(0.5, 2.0);
    _retune();
    notifyListeners();
  }

  void setJawari(double value) {
    _jawari = value.clamp(0.0, 1.0);
    _retune();
    notifyListeners();
  }

  void setVolume(double value) {
    _volume = value.clamp(0.0, 1.0);
    final loop = _loop;
    if (loop != null) backend.setLoopGain(loop, _volume);
    notifyListeners();
  }

  Future<void> start() async {
    if (_running) return;
    if (!await backend.init()) return;
    _running = true;
    notifyListeners();
    await _renderAndSwap();
  }

  void stop() {
    if (!_running) return;
    _running = false;
    _generation++;
    _debounce?.cancel();
    final loop = _loop;
    _loop = null;
    if (loop != null) backend.stopLoop(loop);
    notifyListeners();
  }

  Future<void> toggle() => _running ? Future<void>.sync(stop) : start();

  void _onSa() {
    if (_running && sa.saHz != _renderedSaHz) _retune();
  }

  void _retune() {
    if (!_running) return;
    _debounce?.cancel();
    _debounce = Timer(retuneDelay, _renderAndSwap);
  }

  Future<void> _renderAndSwap() async {
    final gen = ++_generation;
    final s = spec;
    _rendering = true;
    notifyListeners();
    final watch = Stopwatch()..start();
    final pcm = await TanpuraSynth.renderLoopAsync(s);
    lastRenderMs = watch.elapsedMilliseconds;
    if (gen != _generation || !_running) {
      _rendering = false;
      notifyListeners();
      return;
    }
    const id = 'tanpura:loop';
    // A fresh id each time so the old loop keeps its buffer while it fades.
    final fresh = '$id:$gen';
    await backend.loadBuffer(fresh, pcm, KarplusStrong.sampleRate);
    if (gen != _generation || !_running) {
      await backend.unloadBuffer(fresh);
      _rendering = false;
      notifyListeners();
      return;
    }
    final old = _loop;
    _loop = backend.startLoop(
      fresh,
      _volume,
      fadeInSec: old == null ? 0.6 : 0.5,
    );
    _renderedSaHz = s.saHz;
    if (old != null) backend.stopLoop(old, fadeOutSec: 0.5);
    _rendering = false;
    notifyListeners();
  }

  @override
  void dispose() {
    sa.removeListener(_onSa);
    _debounce?.cancel();
    super.dispose();
  }
}
