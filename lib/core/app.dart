import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:sursaar/l10n/app_localizations.dart';

import '../data/content/chord_library.dart';
import '../data/local/app_database.dart';
import '../data/local/local_store.dart';
import '../music/practice_tool.dart';
import '../repositories/achievement_repository.dart';
import '../repositories/content_repository.dart';
import '../repositories/course_repository.dart';
import '../repositories/lesson_repository.dart';
import '../repositories/practice_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/progress_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/song_repository.dart';
import '../screens/home/activity_tracker.dart';
import '../screens/shell/practice_services.dart';
import '../screens/shell/settings_controller.dart';
import '../tutor/tutor_repository.dart';
import '../models/user_settings.dart';
import 'routing/app_router.dart';
import 'theme/app_theme.dart';

/// Root widget. Dependencies are injected so tests can swap the store and
/// the HTTP client.
class App extends StatefulWidget {
  const App({
    super.key,
    required this.store,
    required this.chordLibrary,
    this.httpClient,
    this.contentUrl,
    this.router,
    this.tools,
  });

  final LocalStore store;
  final ChordLibrary chordLibrary;
  final http.Client? httpClient;
  final String? contentUrl;

  /// Inject a router (tests); otherwise the app creates its own.
  final GoRouter? router;

  /// The practice tools behind the dock. `main` creates it so the tool
  /// controllers can register themselves before the app starts; tests get a
  /// registry of placeholders.
  final PracticeToolRegistry? tools;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AppDatabase _database = AppDatabase(store: widget.store);
  late final ContentRepository _content = ContentRepository(
    store: widget.store,
    client: widget.httpClient,
    contentUrl: widget.contentUrl,
  );
  late final GoRouter _router = widget.router ?? AppRouter.createRouter();
  late final PracticeToolRegistry _tools =
      widget.tools ?? PracticeToolRegistry();
  late final SettingsRepository _settingsRepository = SettingsRepository(
    database: _database,
  );
  late final SettingsController _settings = SettingsController(
    repository: _settingsRepository,
    tools: _tools,
  );
  late final ActivityTracker _tracker = ActivityTracker(
    router: _router,
    settings: _settings,
  );

  @override
  void initState() {
    super.initState();
    _content.bundle.addListener(_onBundleChanged);
    _content.fetchContent();
    _settings.load();
    _tracker; // start listening to the router
  }

  void _onBundleChanged() {
    final bundle = _content.bundle.value;
    if (bundle != null) widget.chordLibrary.addAll(bundle.chords);
  }

  @override
  void dispose() {
    _content.bundle.removeListener(_onBundleChanged);
    _content.dispose();
    _tracker.dispose();
    _settings.dispose();
    if (widget.tools == null) _tools.dispose();
    if (widget.router == null) _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: <RepositoryProvider<dynamic>>[
        RepositoryProvider<AppDatabase>.value(value: _database),
        RepositoryProvider<ContentRepository>.value(value: _content),
        RepositoryProvider<ChordLibrary>.value(value: widget.chordLibrary),
        RepositoryProvider<SongRepository>(
          create: (context) =>
              SongRepository(database: _database, content: _content),
        ),
        RepositoryProvider<LessonRepository>(
          create: (context) =>
              LessonRepository(database: _database, content: _content),
        ),
        RepositoryProvider<CourseRepository>(
          create: (context) =>
              CourseRepository(database: _database, content: _content),
        ),
        RepositoryProvider<ProgressRepository>(
          create: (context) => ProgressRepository(database: _database),
        ),
        RepositoryProvider<PracticeRepository>(
          create: (context) => PracticeRepository(database: _database),
        ),
        RepositoryProvider<AchievementRepository>(
          create: (context) => AchievementRepository(database: _database),
        ),
        RepositoryProvider<ProfileRepository>(
          create: (context) => ProfileRepository(database: _database),
        ),
        RepositoryProvider<SettingsRepository>.value(
          value: _settingsRepository,
        ),
        RepositoryProvider<PracticeServices>.value(
          value: PracticeServices(settings: _settings, tools: _tools),
        ),
        RepositoryProvider<TutorRepository>(
          create: (context) => TutorRepository(
            database: _database,
            songs: context.read<SongRepository>(),
            chordLibrary: widget.chordLibrary,
          ),
          dispose: (tutor) => tutor.dispose(),
        ),
      ],
      child: ListenableBuilder(
        listenable: _settings,
        builder: (context, _) {
          final choice = _settings.settings.themeChoice;
          final light = choice == ThemeChoice.light && AppTheme.lightSelectable;
          final code = _settings.settings.localeCode;
          return MaterialApp.router(
            title: 'SurSaar',
            routerConfig: _router,
            theme: AppTheme.light,
            darkTheme: choice == ThemeChoice.stage
                ? AppTheme.stage
                : AppTheme.dark,
            themeMode: light ? ThemeMode.light : ThemeMode.dark,
            locale: code == 'system' ? null : Locale(code),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
          );
        },
      ),
    );
  }
}
