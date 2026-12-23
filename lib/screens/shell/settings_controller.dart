import 'package:flutter/foundation.dart';

import '../../models/user_settings.dart';
import '../../music/music_context.dart';
import '../../music/practice_tool.dart';
import '../../repositories/settings_repository.dart';

/// The app-wide, observable copy of [UserSettings].
///
/// The theme, locale, dock and home screen listen to this. Other screens still
/// read and write settings through [SettingsRepository] directly, so every
/// change here re-reads the stored settings first and changes only what it
/// means to change; otherwise a stale copy would overwrite their edits.
class SettingsController extends ChangeNotifier {
  SettingsController({
    required SettingsRepository repository,
    PracticeToolRegistry? tools,
  }) : _repository = repository,
       _tools = tools;

  final SettingsRepository _repository;
  final PracticeToolRegistry? _tools;

  UserSettings _settings = const UserSettings();
  bool _loaded = false;
  bool _disposed = false;

  UserSettings get settings => _settings;

  /// False until the stored settings have been read once.
  bool get loaded => _loaded;

  MusicContext get musicContext => _settings.musicContext;

  Future<void> load() async {
    _adopt(await _repository.getSettings());
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  /// Applies [change] to the freshly stored settings and saves the result.
  Future<void> update(
    UserSettings Function(UserSettings current) change,
  ) async {
    final stored = await _repository.getSettings();
    final next = change(stored);
    if (next == stored && _loaded) return;
    await _repository.saveSettings(next);
    _adopt(next);
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  /// Re-reads storage after another screen saved settings.
  Future<void> refresh() => load();

  void _adopt(UserSettings next) {
    _settings = next;
    _tools?.applyMusicContext(next.musicContext);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
