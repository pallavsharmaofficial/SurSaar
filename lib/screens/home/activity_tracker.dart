import 'package:go_router/go_router.dart';

import '../../models/user_settings.dart';
import '../shell/settings_controller.dart';

/// What the learner was last doing, worked out from the route.
class ActivityKind {
  const ActivityKind(this.kind, this.id);

  /// `song`, `lesson`, `course`, `practice`, `tutor`, `library` or `tool`.
  final String kind;

  /// The song, lesson or tool id, when the route has one.
  final String? id;
}

/// Watches the router and remembers the last place worth resuming, so Home
/// can offer it. Screens that are only navigation (the tabs themselves, the
/// settings sheet, onboarding) are never recorded.
class ActivityTracker {
  ActivityTracker({
    required GoRouter router,
    required SettingsController settings,
    DateTime Function()? now,
  }) : _router = router,
       _settings = settings,
       _now = now ?? DateTime.now {
    _router.routerDelegate.addListener(_onRoute);
  }

  final GoRouter _router;
  final SettingsController _settings;
  final DateTime Function() _now;
  String? _last;

  /// The routes worth resuming, with what they are. Null for everything else.
  static ActivityKind? classify(Uri uri) {
    final segments = uri.pathSegments;
    if (segments.isEmpty) return null;
    switch (segments.first) {
      case 'song':
        return ActivityKind('song', segments.length > 1 ? segments[1] : null);
      case 'lesson':
        return ActivityKind('lesson', segments.length > 1 ? segments[1] : null);
      case 'course':
        return ActivityKind('course', segments.length > 1 ? segments[1] : null);
      case 'practice':
        return ActivityKind(
          'practice',
          segments.length > 2 ? segments[2] : null,
        );
      case 'tutor':
        return segments.length > 2 && segments[1] == 'song'
            ? ActivityKind('tutor', segments[2])
            : null;
      case 'tuner':
      case 'metronome':
      case 'tanpura':
      case 'chords':
      case 'patterns':
        return ActivityKind('tool', segments.first);
      default:
        return null;
    }
  }

  void _onRoute() {
    final uri = _router.routerDelegate.currentConfiguration.uri;
    final location = uri.toString();
    if (classify(uri) == null || location == _last) return;
    _last = location;
    _settings.update(
      (s) => s.copyWith(
        lastActivity: LastActivity(location: location, at: _now()),
      ),
    );
  }

  void dispose() => _router.routerDelegate.removeListener(_onRoute);
}
