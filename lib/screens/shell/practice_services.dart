import '../../music/practice_tool.dart';
import 'settings_controller.dart';

/// What the shell, dock, home and onboarding read from the widget tree.
///
/// A plain holder rather than providing the two [Listenable]s directly,
/// because `RepositoryProvider` refuses to carry a Listenable (it would not
/// rebuild dependants). Widgets listen with `ListenableBuilder` instead.
class PracticeServices {
  const PracticeServices({required this.settings, required this.tools});

  final SettingsController settings;
  final PracticeToolRegistry tools;
}
