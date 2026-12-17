import 'package:flutter/foundation.dart';

import '../engine/audio_backend.dart';
import '../engine/audio_backend_factory.dart';
import '../engine/sound_bank.dart';
import 'chord_player.dart';
import 'metronome_controller.dart';
import 'sa_controller.dart';
import 'tanpura_controller.dart';
import 'wake_lock.dart';

/// The practice tools as one object that lives as long as the app.
///
/// Screens come and go; the metronome and the tanpura belong here, so they
/// keep sounding while the player opens the chord library. A dock can
/// listen to this and show what is running:
///
/// ```dart
/// final tools = PracticeTools.instance;
/// ListenableBuilder(listenable: tools, builder: (_, __) => ...tools.activeTools);
/// tools.metronome.toggle();
/// tools.tanpura.start();
/// tools.sa.setSaNote(50);          // moves tanpura, fretboard and scales
/// ```
class PracticeTools extends ChangeNotifier {
  PracticeTools({AudioBackend? backend, WakeLockPort? wakeLock})
    : backend = backend ?? createAudioBackend(),
      _wakeLock = wakeLock ?? const PlatformWakeLock() {
    bank = SoundBank(this.backend);
    sa = SaController();
    metronome = MetronomeController(backend: this.backend, bank: bank);
    tanpura = TanpuraController(backend: this.backend, bank: bank, sa: sa);
    chords = ChordPlayer(backend: this.backend, bank: bank, sa: sa);
    metronome.addListener(_update);
    tanpura.addListener(_update);
    sa.load();
  }

  static PracticeTools? _instance;

  /// The app-wide instance, created on first use.
  static PracticeTools get instance => _instance ??= PracticeTools();

  /// Replaces the shared instance (tests).
  @visibleForTesting
  static set instance(PracticeTools value) => _instance = value;

  /// Builds the shared instance with its ports chosen, before anything reads
  /// [instance]. main.dart uses this to hand over a [NoWakeLock]: the dock's
  /// registry is the only part that knows about every tool, so it keeps the
  /// screen awake and this side does not, or the two race and the screen
  /// stays lit after the last tool stops.
  static void configure({AudioBackend? backend, WakeLockPort? wakeLock}) {
    assert(
      _instance == null,
      'configure() must run before anything reads PracticeTools.instance',
    );
    _instance = PracticeTools(backend: backend, wakeLock: wakeLock);
  }

  final AudioBackend backend;
  final WakeLockPort _wakeLock;
  late final SoundBank bank;
  late final SaController sa;
  late final MetronomeController metronome;
  late final TanpuraController tanpura;
  late final ChordPlayer chords;

  bool _tunerListening = false;
  bool _wakeHeld = false;

  /// Starts the audio device. Call from a tap: browsers keep audio
  /// suspended until the user has touched the page.
  Future<bool> ensureAudio() => backend.init();

  /// Set by the tuner while the microphone is open.
  void setTunerListening(bool value) {
    if (value == _tunerListening) return;
    _tunerListening = value;
    _update();
  }

  bool get tunerListening => _tunerListening;

  /// Names of the tools making sound or listening right now.
  List<String> get activeTools => <String>[
    if (metronome.running) 'metronome',
    if (tanpura.running) 'tanpura',
    if (_tunerListening) 'tuner',
  ];

  bool get anyRunning => activeTools.isNotEmpty;

  /// Stops everything.
  void stopAll() {
    metronome.stop();
    tanpura.stop();
  }

  void _update() {
    final hold = anyRunning;
    if (hold != _wakeHeld) {
      _wakeHeld = hold;
      hold ? _wakeLock.enable() : _wakeLock.disable();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    metronome.removeListener(_update);
    tanpura.removeListener(_update);
    metronome.dispose();
    tanpura.dispose();
    sa.dispose();
    super.dispose();
  }
}
