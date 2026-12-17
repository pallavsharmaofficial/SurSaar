import 'dart:typed_data';

import '../music/rhythm.dart';
import '../synth/click_synth.dart';
import '../synth/karplus_strong.dart';
import '../synth/strum_synth.dart';
import 'audio_backend.dart';

/// Renders sounds on demand and keeps them loaded in the [AudioBackend].
class SoundBank {
  SoundBank(this.backend, {StrumSynth? synth}) : synth = synth ?? StrumSynth();

  final AudioBackend backend;
  final StrumSynth synth;
  bool _clicks = false;
  final Set<String> _loadedChords = <String>{};

  static const int rate = KarplusStrong.sampleRate;

  static Future<void> _yield() => Future<void>.delayed(Duration.zero);

  Future<void> ensureClicks() async {
    if (_clicks || !backend.isReady) return;
    for (final id in ClickSynth.ids) {
      await backend.loadBuffer(id, ClickSynth.render(id), rate);
    }
    await backend.loadBuffer(RhythmBuilder.mute, synth.mute(), rate);
    _clicks = true;
  }

  /// Loads `<key>:d` and `<key>:u` for a chord. [midiNotes] low to high.
  Future<String> ensureChord(String key, List<int> midiNotes) async {
    if (!backend.isReady) return key;
    if (_loadedChords.add(key)) {
      await backend.loadBuffer(
        '$key:d',
        synth.strum(midiNotes, down: true),
        rate,
      );
      await _yield();
      await backend.loadBuffer(
        '$key:u',
        synth.strum(midiNotes, down: false),
        rate,
      );
      await _yield();
      if (synth.cachedFrames > rate * 60 * 4) synth.clearCache();
    }
    return key;
  }

  /// Loads a plucked note and returns its buffer id.
  Future<String> ensureNote(int midi) async {
    final id = 'note:$midi';
    if (backend.isReady && !backend.hasBuffer(id)) {
      await backend.loadBuffer(id, synth.note(midi), rate);
    }
    return id;
  }

  static String chordKey(List<int> midiNotes) => 'chord:${midiNotes.join('-')}';

  Future<void> loadPcm(String id, Float32List pcm) =>
      backend.loadBuffer(id, pcm, rate);
}
