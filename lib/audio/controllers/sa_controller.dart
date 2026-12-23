import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../music/music_context.dart';
import '../../music/pitch.dart';
import '../../music/sa_setting.dart';
import '../../music/scales.dart';
import '../music/pitch_math.dart';
import '../music/sa.dart';

/// The one Sa the whole practice area is built around.
///
/// The tanpura sounds it, the fretboard names every note against it and the
/// scale view highlights the scale from it: change it once, everywhere
/// follows. It also holds the system that leads (Western note names or
/// swaras), A4, and the capo, since all of those change what the views show.
///
/// The app-wide choice lives in [MusicContext] (set from the shell's Sa chip).
/// [applyMusicContext] takes it in; when the player changes Sa on one of the
/// practice screens, [onContextChanged] hands the new context back so the
/// shell stays the single source of truth. What a [MusicContext] cannot hold
/// stays here: Sa's fine tuning in cents (singers sit between notes), the
/// capo and the chosen scale.
class SaController extends ChangeNotifier {
  SaController({MusicContext context = const MusicContext()})
    : _context = context,
      _fineCents = 0;

  static const String _kCents = 'tools.sa_cents';
  static const String _kCapo = 'tools.capo';
  static const String _kScale = 'tools.scale';

  MusicContext _context;
  double _fineCents;
  int _capo = 0;
  String _scaleId = 'major';

  /// Called when this controller changes Sa, the system or A4 itself.
  ValueChanged<MusicContext>? onContextChanged;

  MusicContext get context => _context;
  MusicSystem get system => _context.system;
  bool get swara => _context.isClassical;
  double get a4 => _context.a4;

  /// Sa as a continuous pitch: the note plus the fine tuning.
  SaPitch get sa => SaPitch(_context.sa.midi + _fineCents / 100);
  double get saHz => sa.hzAt(a4: a4);

  /// Fine tuning of Sa in cents, -50..+50.
  double get fineCents => _fineCents;

  /// Capo fret, 0 = none.
  int get capo => _capo;
  ScaleDef get scale => ScaleCatalog.byId(_scaleId);

  /// Takes the app-wide context (from the dock or the settings sheet).
  void applyMusicContext(MusicContext value) {
    if (value == _context) return;
    _context = value;
    notifyListeners();
  }

  void setSaNote(int midi) {
    final pc = Pitch.wrap(midi);
    final oct = (midi ~/ 12 - 1).clamp(
      SaSetting.minOctave,
      SaSetting.maxOctave,
    );
    _publish(
      _context.copyWith(
        sa: SaSetting(pitchClass: pc, octave: oct),
      ),
    );
  }

  /// Moves Sa by [cents] around its note (a singer's fine tuning).
  void setFineCents(double cents) {
    final v = cents.clamp(-50.0, 50.0).toDouble();
    if (v == _fineCents) return;
    _fineCents = v;
    notifyListeners();
    _save();
  }

  void setSystem(MusicSystem value) =>
      _publish(_context.copyWith(system: value));

  void setCapo(int fret) {
    final value = fret.clamp(0, 12);
    if (value == _capo) return;
    _capo = value;
    notifyListeners();
    _save();
  }

  void setScale(String id) {
    if (id == _scaleId) return;
    _scaleId = id;
    notifyListeners();
    _save();
  }

  void _publish(MusicContext next) {
    if (next == _context) return;
    _context = next;
    notifyListeners();
    onContextChanged?.call(next);
    _save();
  }

  /// The label for sounding note [midi] in the current system.
  String label(int midi, {bool hindi = false}) =>
      NoteLabels.label(midi, sa, system, hindi: hindi);

  /// The same note in the other vocabulary, for a smaller second line.
  String otherLabel(int midi, {bool hindi = false}) =>
      NoteLabels.otherLabel(midi, sa, system, hindi: hindi);

  /// Whether sounding note [midi] belongs to the chosen scale from Sa.
  bool inScale(int midi) =>
      scale.intervals.contains(NoteLabels.degreeOf(midi, sa));

  bool isSa(int midi) => NoteLabels.degreeOf(midi, sa) == 0;

  /// Names Sa for display: `C#3`, with `+12¢` when it is off the note.
  String get saLabel {
    final c = _fineCents.round();
    final note = PitchMath.noteWithOctave(_context.sa.midi);
    return c == 0 ? note : '$note ${c > 0 ? '+' : ''}$c¢';
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _fineCents = (prefs.getDouble(_kCents) ?? 0).clamp(-50.0, 50.0);
      _capo = (prefs.getInt(_kCapo) ?? 0).clamp(0, 12);
      _scaleId = prefs.getString(_kScale) ?? 'major';
      notifyListeners();
    } catch (_) {
      // No storage (tests): keep the defaults.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kCents, _fineCents);
      await prefs.setInt(_kCapo, _capo);
      await prefs.setString(_kScale, _scaleId);
    } catch (_) {}
  }
}
