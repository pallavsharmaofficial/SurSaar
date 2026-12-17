import '../engine/audio_backend.dart';
import '../engine/sound_bank.dart';
import '../music/pitch_math.dart';
import 'sa_controller.dart';

/// Plays single chords and notes for the chord library, the fretboard and
/// the tuner's reference tone.
class ChordPlayer {
  ChordPlayer({required this.backend, required this.bank, required this.sa});

  final AudioBackend backend;
  final SoundBank bank;
  final SaController sa;

  /// Strums [fretted] (the notes as fingered, low to high). The capo raises
  /// everything by its fret, as it does on a real neck.
  Future<void> strumChord(List<int> fretted, {bool down = true}) async {
    if (!await backend.init() || fretted.isEmpty) return;
    final sounding = <int>[for (final n in fretted) n + sa.capo];
    await bank.ensureClicks();
    final key = await bank.ensureChord(SoundBank.chordKey(sounding), sounding);
    backend.schedule('$key:${down ? 'd' : 'u'}', backend.now + 0.01, 1);
  }

  /// Plays one note at its sounding pitch.
  Future<void> playNote(int midi) async {
    if (!await backend.init()) return;
    final id = await bank.ensureNote(midi);
    backend.schedule(id, backend.now + 0.01, 0.9);
  }

  /// A pitch that is not a whole semitone (for the tuner's "A4 = 432").
  Future<void> playHz(double hz) async {
    final midi = PitchMath.hzToMidi(hz).round();
    await playNote(midi);
  }
}
