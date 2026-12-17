import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sursaar/l10n/app_localizations.dart';

import '../../blocs/song_finder/song_finder_bloc.dart';
import '../../blocs/song_finder/song_finder_event.dart';
import '../../blocs/song_finder/song_finder_state.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_palette.dart';
import '../../data/content/chord_library.dart';
import '../../models/user_settings.dart';
import '../../music/music_context.dart';
import '../../music/practice_tool.dart';
import '../../music/scales.dart';
import '../../repositories/settings_repository.dart';
import '../../repositories/song_repository.dart';
import '../../widgets/capo_slider.dart';
import '../../widgets/chord_chip.dart';
import '../../widgets/enhanced_song_card.dart';
import '../../widgets/music_widgets.dart';
import '../../widgets/practice_strings.dart';
import '../../widgets/quick_practice_sheet.dart';
import '../../widgets/section_header.dart';
import '../../widgets/teacher/chord_diagram.dart';
import '../shell/music_settings_sheet.dart';
import '../shell/practice_services.dart';
import '../teacher/teacher_screen.dart';
import 'activity_tracker.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _OnboardingGate(
      child: BlocProvider(
        create: (context) =>
            SongFinderBloc(repository: context.read<SongRepository>())
              ..add(const SongFinderStarted()),
        child: const _HomeView(),
      ),
    );
  }
}

class _HomeView extends StatelessWidget {
  const _HomeView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final s = PracticeStrings.of(context);
    final theme = Theme.of(context);
    final controller = context.read<PracticeServices>().settings;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          context.read<SongFinderBloc>().add(const SongFinderRefreshed());
        },
        child: CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _greeting(s),
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: s.searchSongs,
                      icon: const Icon(Icons.search_rounded),
                      onPressed: () => context.pushNamed('search'),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  final settings = controller.settings;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        if (settings.lastActivity != null)
                          _ResumeCard(activity: settings.lastActivity!)
                        else
                          const _StartHereCard(),
                        if (!settings.saChosen) ...<Widget>[
                          const SizedBox(height: 12),
                          const _SaPromptCard(),
                        ],
                        const SizedBox(height: 12),
                        _ScaleCard(context: settings.musicContext),
                        const SizedBox(height: 12),
                        _TeacherHero(l10n: l10n),
                      ],
                    ),
                  );
                },
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.findSongsHeadline,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.songFinderDescription,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            BlocBuilder<SongFinderBloc, SongFinderState>(
              builder: (context, state) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        SectionHeader(title: l10n.selectChordLabel),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppConstants.chords
                              .map(
                                (chord) => ChordChip(
                                  chord: chord,
                                  isSelected: chord == state.selectedChord,
                                  onSelected: () => context
                                      .read<SongFinderBloc>()
                                      .add(SongFinderChordSelected(chord)),
                                ),
                              )
                              .toList(growable: false),
                        ),
                        const SizedBox(height: 24),
                        CapoSlider(
                          capoFret: state.capoFret,
                          maxCapoFret: AppConstants.maxCapoFret,
                          onChanged: (value) => context
                              .read<SongFinderBloc>()
                              .add(SongFinderCapoUpdated(value)),
                        ),
                        const SizedBox(height: 24),
                        SectionHeader(
                          title: l10n.recommendedSongsLabel,
                          trailing: state.filteredSongs.isNotEmpty
                              ? Text(
                                  '${state.filteredSongs.length} ${l10n.songs}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: AppPalette.of(context).primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                );
              },
            ),
            BlocBuilder<SongFinderBloc, SongFinderState>(
              builder: (context, state) {
                if (state.status == SongFinderStatus.loading) {
                  return const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (state.filteredSongs.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(
                              Icons.music_off,
                              size: 80,
                              color: AppPalette.of(context).muted,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.noSongsFound,
                              style: theme.textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              l10n.tryDifferentChord,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: state.filteredSongs.length,
                    itemBuilder: (context, index) {
                      final song = state.filteredSongs[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child:
                            EnhancedSongCard(
                                  song: song,
                                  capoFret: state.capoFret,
                                  onTap: () async {
                                    await context.pushNamed(
                                      'songDetail',
                                      pathParameters: <String, String>{
                                        'id': song.id,
                                      },
                                      extra: song,
                                    );
                                    if (context.mounted) {
                                      context.read<SongFinderBloc>().add(
                                        const SongFinderRefreshed(),
                                      );
                                    }
                                  },
                                )
                                .animate(
                                  // Only the first screenful is staggered.
                                  delay: Duration(
                                    milliseconds: 60 * (index < 8 ? index : 8),
                                  ),
                                )
                                .fadeIn(duration: 350.ms)
                                .slideY(begin: 0.05, end: 0),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _greeting(PracticeStrings s) {
  final h = DateTime.now().hour;
  if (h < 12) return s.greetingMorning;
  if (h < 17) return s.greetingAfternoon;
  return s.greetingEvening;
}

/// Big, calm card at the top of Home.
class _HomeCard extends StatelessWidget {
  const _HomeCard({required this.child, this.accent = false});

  final Widget child;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: accent ? p.selected : p.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent ? p.accent : p.divider),
      ),
      child: child,
    );
  }
}

/// Reopens the last song, lesson, practice or tool.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.activity});

  final LastActivity activity;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    final theme = Theme.of(context);
    final uri = Uri.parse(activity.location);
    final kind = ActivityTracker.classify(uri);
    final minutes = DateTime.now().difference(activity.at).inMinutes;
    return _HomeCard(
      accent: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            s.homeContinue,
            style: theme.textTheme.labelMedium?.copyWith(color: p.onSelected),
          ),
          const SizedBox(height: 6),
          FutureBuilder<String>(
            future: _title(context, uri, kind),
            builder: (context, snapshot) => Text(
              snapshot.data ?? s.resumeKind(kind?.kind ?? 'tool'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(color: p.onSelected),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${s.resumeKind(kind?.kind ?? 'tool')}  ·  ${s.agoMinutes(minutes)}',
            style: theme.textTheme.bodySmall?.copyWith(color: p.onSelected),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.push(activity.location),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(s.homeContinueButton),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Future<String> _title(
    BuildContext context,
    Uri uri,
    ActivityKind? kind,
  ) async {
    final s = PracticeStrings.of(context);
    final system = context
        .read<PracticeServices>()
        .settings
        .settings
        .musicSystem;
    if (kind == null) return s.resumeKind('tool');
    switch (kind.kind) {
      case 'tool':
        final id = PracticeToolId.values.firstWhere(
          (t) => t.name == kind.id,
          orElse: () => PracticeToolId.tuner,
        );
        return s.toolName(id, system);
      case 'song':
      case 'tutor':
        return _songTitle(context, kind.id);
      case 'practice':
        if (uri.pathSegments.length > 1 && uri.pathSegments[1] == 'song') {
          return _songTitle(context, kind.id);
        }
        if (uri.pathSegments.length > 1 && uri.pathSegments[1] == 'adhoc') {
          final chords = (uri.queryParameters['chords'] ?? '')
              .split(',')
              .where((c) => c.isNotEmpty)
              .join('  ·  ');
          return chords.isEmpty ? s.resumeKind('practice') : chords;
        }
        return _pretty(kind.id);
      default:
        return _pretty(kind.id);
    }
  }

  Future<String> _songTitle(BuildContext context, String? id) async {
    if (id == null) return '';
    final song = await context.read<SongRepository>().getSongById(id);
    return song?.title ?? _pretty(id);
  }

  static String _pretty(String? id) {
    if (id == null || id.isEmpty) return '';
    final words = id.split(RegExp(r'[_\-]')).where((w) => w.isNotEmpty);
    return words.map((w) => w[0].toUpperCase() + w.substring(1)).join(' ');
  }
}

/// Asks for Sa until the learner has chosen it.
class _SaPromptCard extends StatelessWidget {
  const _SaPromptCard();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    final theme = Theme.of(context);
    return _HomeCard(
      child: Row(
        children: <Widget>[
          Icon(Icons.graphic_eq_rounded, color: p.accent, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(s.homeSaPromptTitle, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(s.homeSaPromptBody, style: theme.textTheme.bodySmall),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => MusicSettingsSheet.show(context),
                  child: Text(s.homeSaPromptButton),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The notes of a scale in the learner's key, each with both names. In
/// classical mode the choices are thaats and the key is Sa.
class _ScaleCard extends StatefulWidget {
  const _ScaleCard({required this.context});

  final MusicContext context;

  @override
  State<_ScaleCard> createState() => _ScaleCardState();
}

class _ScaleCardState extends State<_ScaleCard> {
  String? _western;
  String? _thaat;

  @override
  Widget build(BuildContext context) {
    final mc = widget.context;
    final s = PracticeStrings.of(context);
    final p = AppPalette.of(context);
    final theme = Theme.of(context);
    final classical = mc.isClassical;
    final options = classical ? Thaats.all : WesternScales.all;
    final currentId = classical
        ? (_thaat ?? Thaats.bilawal.id)
        : (_western ?? WesternScales.major.id);
    final scale = options.firstWhere(
      (o) => o.id == currentId,
      orElse: () => options.first,
    );
    final root = mc.sa.pitchClass;
    final names = <NoteName>[
      for (final pc in scale.pitchClasses(root))
        mc.nameOf(pc, devanagari: s.hi),
    ];
    final keyName = classical ? s.saChip(mc.sa.westernName) : mc.sa.westernName;
    return _HomeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(s.homeScaleTitle, style: theme.textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(
            s.scaleHeading(keyName, s.hi ? scale.nameHi : scale.nameEn),
            style: theme.textTheme.titleLarge?.copyWith(color: p.accent),
          ),
          if (scale.westernEquivalent != null && classical)
            Text(scale.westernEquivalent!, style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                for (final o in options)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.hi ? o.nameHi : o.nameEn),
                      selected: o.id == scale.id,
                      onSelected: (_) => setState(() {
                        if (classical) {
                          _thaat = o.id;
                        } else {
                          _western = o.id;
                        }
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (var i = 0; i < names.length; i++)
                NotePill(name: names[i], highlight: i == 0),
            ],
          ),
        ],
      ),
    );
  }
}

class _TeacherHero extends StatelessWidget {
  const _TeacherHero({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = Theme.of(context);
    return _HomeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.auto_awesome_rounded, color: p.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l10n.aiTeacher, style: theme.textTheme.titleLarge),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(l10n.aiTeacherTagline, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              FilledButton.icon(
                onPressed: () => QuickPracticeSheet.show(context),
                icon: const Icon(Icons.bolt_rounded),
                label: Text(l10n.quickPractice),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/learn'),
                icon: const Icon(Icons.school_rounded),
                label: Text(l10n.learnWithTutor),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/library'),
                icon: const Icon(Icons.library_music_outlined),
                label: Text(l10n.songLibrary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens the onboarding cards the first time the app starts.
class _OnboardingGate extends StatefulWidget {
  const _OnboardingGate({required this.child});

  final Widget child;

  @override
  State<_OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<_OnboardingGate> {
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    if (_checked) return;
    _checked = true;
    final settings = await context.read<SettingsRepository>().getSettings();
    if (!mounted || settings.onboardingSeen) return;
    context.push('/onboarding');
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The easiest possible first step for a new guitarist.
class _StartHereCard extends StatelessWidget {
  const _StartHereCard();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = PracticeStrings.of(context);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final voicing = context.read<ChordLibrary>().voicingFor('Em');
    return _HomeCard(
      accent: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.startHere,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: p.onSelected,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.homeStartTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: p.onSelected,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.homeStartBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: p.onSelected,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () =>
                      context.push(adhocPracticeLocation(const <String>['Em'])),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(s.homeStartButton),
                ),
              ],
            ),
          ),
          if (voicing != null) ...<Widget>[
            const SizedBox(width: 12),
            ChordDiagram(voicing: voicing, size: 84, color: p.onSelected),
          ],
        ],
      ),
    );
  }
}
