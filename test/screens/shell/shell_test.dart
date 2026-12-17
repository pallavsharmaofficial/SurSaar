import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sursaar/models/user_settings.dart';
import 'package:sursaar/music/music_context.dart';
import 'package:sursaar/music/practice_tool.dart';
import 'package:sursaar/music/sa_setting.dart';
import 'package:sursaar/screens/home/activity_tracker.dart';
import 'package:sursaar/screens/shell/app_shell_screen.dart';
import 'package:sursaar/screens/shell/music_settings_sheet.dart';
import 'package:sursaar/screens/shell/practice_dock.dart';

import '../test_app.dart';

class _RecordingTool extends PlaceholderPracticeTool {
  _RecordingTool(super.id);

  final List<MusicContext> contexts = <MusicContext>[];

  @override
  void applyMusicContext(MusicContext context) {
    contexts.add(context);
    super.applyMusicContext(context);
  }
}

Future<Map<String, dynamic>> _stored(dynamic store) async =>
    jsonDecode((await store.getString('settings'))!) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('layout across sizes, themes, languages and text scale', () {
    const sizes = <String, Size>{
      'small phone': Size(320, 568),
      'portrait phone': Size(360, 740),
      'landscape phone': Size(740, 360),
      'short landscape': Size(640, 320),
      'tablet': Size(1024, 768),
      'desktop': Size(1400, 900),
    };
    const routes = <String>[
      '/home',
      '/learn',
      '/progress',
      '/profile',
      '/tuner',
      '/metronome',
    ];

    for (final size in sizes.entries) {
      for (final theme in const <String>['dark', 'stage']) {
        for (final lang in const <String>['en', 'hi']) {
          for (final scale in const <double>[1.0, 1.4]) {
            testWidgets(
              '${size.key} $theme $lang ${scale}x: dock on every route, no overflow',
              (tester) async {
                for (final route in routes) {
                  await pumpTestApp(
                    tester,
                    route: route,
                    size: size.value,
                    textScale: scale,
                    settings: <String, dynamic>{
                      'theme_choice': theme,
                      'locale_code': lang,
                    },
                  );
                  expect(
                    find.byType(DockButton),
                    findsNWidgets(5),
                    reason: route,
                  );
                  for (final e in find.byType(DockButton).evaluate()) {
                    final rect = tester.getRect(find.byWidget(e.widget));
                    expect(
                      rect.shortestSide,
                      greaterThanOrEqualTo(48),
                      reason: '$route ${rect.size}',
                    );
                  }
                }
              },
            );
          }
        }
      }
    }
  });

  group('shell arrangement', () {
    test('layout is chosen by the window, not the platform', () {
      expect(ShellLayout.forSize(const Size(360, 740)), ShellLayout.phone);
      expect(ShellLayout.forSize(const Size(740, 360)), ShellLayout.compact);
      expect(ShellLayout.forSize(const Size(1024, 768)), ShellLayout.wide);
      expect(ShellLayout.forSize(const Size(1400, 900)), ShellLayout.wide);
      expect(ShellLayout.forSize(const Size(600, 900)), ShellLayout.phone);
    });

    testWidgets(
      'portrait: dock above the tab bar; landscape: dock on the right',
      (tester) async {
        await pumpTestApp(tester, size: const Size(360, 740));
        final dockP = tester.getRect(find.byType(PracticeDock));
        final tabsP = tester.getTopLeft(find.text('Home').last);
        expect(dockP.bottom, lessThanOrEqualTo(tabsP.dy + 1));
        expect(dockP.width, 360);

        await pumpTestApp(tester, size: const Size(740, 360));
        final dockL = tester.getRect(find.byType(PracticeDock));
        expect(dockL.right, 740);
        expect(dockL.width, PracticeDock.verticalWidth);
        expect(dockL.height, 360);
      },
    );

    testWidgets('the top bar carries the switch and Sa on tab roots only', (
      tester,
    ) async {
      await pumpTestApp(tester, size: const Size(360, 740));
      expect(find.text('C D E'), findsOneWidget);
      expect(find.text('सा रे ग'), findsOneWidget);
      final (router, _) = await pumpTestApp(tester, size: const Size(360, 740));
      router.go('/song/kabira');
      await settle(tester);
      expect(find.text('C D E'), findsNothing);
      expect(find.byType(PracticeDock), findsOneWidget, reason: 'dock stays');
    });

    test('routes map to tabs and tools', () {
      expect(AppShellScreen.tabFor('/home'), 0);
      expect(AppShellScreen.tabFor('/song/kabira'), 0);
      expect(AppShellScreen.tabFor('/tutor/insights'), 1);
      expect(AppShellScreen.tabFor('/tuner'), isNull);
      expect(AppShellScreen.toolFor('/tanpura'), PracticeToolId.tanpura);
      expect(AppShellScreen.toolFor('/tanpura/extra'), PracticeToolId.tanpura);
      expect(AppShellScreen.toolFor('/tanpurax'), isNull);
      expect(AppShellScreen.showsTopBar('/metronome'), isTrue);
      expect(AppShellScreen.showsTopBar('/song/x'), isFalse);
    });
  });

  group('the dock inside the app', () {
    testWidgets(
      'start the metronome, keep it running across screens, stop it',
      (tester) async {
        final awake = <bool>[];
        final registry = PracticeToolRegistry(
          keepAwake: (v) async => awake.add(v),
        );
        addTearDown(registry.dispose);
        final (router, _) = await pumpTestApp(
          tester,
          size: const Size(360, 740),
          tools: registry,
        );
        await tester.tap(find.text('Beat'));
        await tester.pump();
        expect(registry.tool(PracticeToolId.metronome).isRunning, isTrue);
        expect(awake, <bool>[true]);

        router.go('/learn');
        await settle(tester);
        expect(
          registry.tool(PracticeToolId.metronome).isRunning,
          isTrue,
          reason: 'navigating does not stop the click',
        );
        expect(find.text('80 BPM'), findsOneWidget);

        final semantics = tester.ensureSemantics();
        await tester.tap(find.bySemanticsLabel('Stop Metronome'));
        semantics.dispose();
        await tester.pump();
        expect(registry.tool(PracticeToolId.metronome).isRunning, isFalse);
        expect(awake, <bool>[true, false]);
      },
    );

    testWidgets(
      'a tool screen registered by the tool replaces the placeholder',
      (tester) async {
        final registry = PracticeToolRegistry();
        addTearDown(registry.dispose);
        registry.register(
          PlaceholderPracticeTool(PracticeToolId.chords),
          screen: (_) => const Center(child: Text('Real chord screen')),
        );
        final (router, _) = await pumpTestApp(tester, tools: registry);
        router.go('/chords');
        await settle(tester);
        expect(find.text('Real chord screen'), findsOneWidget);
        router.go('/patterns');
        await settle(tester);
        expect(find.text('Real chord screen'), findsNothing);
        expect(find.text('Strumming patterns'), findsWidgets);
      },
    );

    testWidgets(
      'switching to classical relabels the dock and tells every tool',
      (tester) async {
        final tool = _RecordingTool(PracticeToolId.tanpura);
        final registry = PracticeToolRegistry();
        addTearDown(registry.dispose);
        registry.register(tool);
        final (_, store) = await pumpTestApp(
          tester,
          size: const Size(360, 740),
          tools: registry,
        );
        expect(find.text('Beat'), findsOneWidget);
        await tester.tap(find.text('सा रे ग'));
        await settle(tester);
        expect(find.text('Taal'), findsOneWidget);
        expect(find.text('Beat'), findsNothing);
        expect(tool.contexts.last.system, MusicSystem.classical);
        expect((await _stored(store))['music_system'], 'classical');
      },
    );

    testWidgets('moving Sa retunes every tool and is remembered', (
      tester,
    ) async {
      final tool = _RecordingTool(PracticeToolId.tanpura);
      final registry = PracticeToolRegistry();
      addTearDown(registry.dispose);
      registry.register(tool);
      final (_, store) = await pumpTestApp(
        tester,
        size: const Size(360, 740),
        tools: registry,
      );
      await tester.tap(find.byType(SaChipButton));
      await settle(tester);
      expect(find.text('Your music'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(MusicSettingsSheet),
          matching: find.text('D'),
        ),
      );
      await settle(tester);
      expect(tool.contexts.last.sa.pitchClass, 2);
      await tester.tap(find.byTooltip('Sa up one semitone'));
      await settle(tester);
      expect(tool.contexts.last.sa.pitchClass, 3);
      expect(find.textContaining('Sa = D#'), findsOneWidget);

      final saved = await _stored(store);
      expect(saved['sa_pitch_class'], 3);
      expect(saved['sa_chosen'], isTrue);
    });

    testWidgets('stage mode and Hindi apply from the sheet', (tester) async {
      await pumpTestApp(tester, size: const Size(360, 740));
      await tester.tap(find.byType(SaChipButton));
      await settle(tester);
      await tester.ensureVisible(find.text('Stage'));
      await tester.tap(find.text('Stage'));
      await settle(tester);
      expect(
        Theme.of(
          tester.element(find.byType(Scaffold).first),
        ).scaffoldBackgroundColor,
        const Color(0xFF000000),
      );
      await tester.ensureVisible(find.text('हिन्दी'));
      await tester.tap(find.text('हिन्दी'));
      await settle(tester);
      expect(find.text('आपका संगीत'), findsOneWidget);
    });
  });

  group('home remembers what you were doing', () {
    test('only resumable routes are recorded', () {
      expect(ActivityTracker.classify(Uri.parse('/home')), isNull);
      expect(ActivityTracker.classify(Uri.parse('/learn')), isNull);
      expect(ActivityTracker.classify(Uri.parse('/onboarding')), isNull);
      expect(ActivityTracker.classify(Uri.parse('/song/kabira'))!.id, 'kabira');
      expect(
        ActivityTracker.classify(Uri.parse('/practice/song/kabira'))!.kind,
        'practice',
      );
      expect(
        ActivityTracker.classify(Uri.parse('/tutor/song/kabira/step/2'))!.kind,
        'tutor',
      );
      expect(ActivityTracker.classify(Uri.parse('/tutor/insights')), isNull);
      expect(ActivityTracker.classify(Uri.parse('/metronome'))!.kind, 'tool');
    });

    testWidgets('visiting a song offers it back on Home', (tester) async {
      final (router, store) = await pumpTestApp(
        tester,
        size: const Size(1400, 1800),
      );
      expect(find.text('Start here'), findsOneWidget);
      router.go('/song/kabira');
      await settle(tester);
      expect(
        (await _stored(store))['last_activity']['location'],
        '/song/kabira',
      );
      router.go('/home');
      await settle(tester);
      expect(find.text('Pick up where you left off'), findsOneWidget);
      expect(find.text('Kabira'), findsWidgets);
      expect(find.text('Start here'), findsNothing);
      await tester.tap(find.text('Continue'));
      await settle(tester);
      expect(find.text('Practise with the AI Teacher'), findsOneWidget);
    });

    testWidgets('Home asks for Sa until it is chosen', (tester) async {
      await pumpTestApp(tester, size: const Size(1400, 1800));
      expect(find.text('Set your Sa'), findsOneWidget);
      await pumpTestApp(
        tester,
        size: const Size(1400, 1800),
        settings: <String, dynamic>{'sa_chosen': true},
      );
      expect(find.text('Set your Sa'), findsNothing);
    });

    testWidgets('the scale card shows both names and follows Sa and system', (
      tester,
    ) async {
      await pumpTestApp(
        tester,
        size: const Size(1400, 1800),
        settings: <String, dynamic>{
          'sa_pitch_class': 2,
          'sa_chosen': true,
          'music_system': 'classical',
        },
      );
      expect(find.text('Sa D'), findsWidgets);
      // Bilawal from D: D E F# G A B C#, led by swara, western beneath.
      for (final n in <String>['Re', 'Ga', 'Ma', 'Pa', 'Dha', 'Ni']) {
        expect(find.text(n), findsWidgets, reason: n);
      }
      expect(find.text('F#'), findsWidgets);
      expect(find.text('C#'), findsWidgets);
    });
  });

  group('settings', () {
    test('new fields round trip and old stored settings still load', () {
      final s = const UserSettings().copyWith(
        musicSystem: MusicSystem.classical,
        saPitchClass: 5,
        saOctave: 4,
        saChosen: true,
        a4Hz: 432,
        instrument: Instrument.both,
        themeChoice: ThemeChoice.stage,
        localeCode: 'hi',
        lastActivity: LastActivity(
          location: '/tuner',
          at: DateTime.utc(2026, 1, 2),
        ),
      );
      expect(UserSettings.fromMap(s.toMap()), s);
      expect(s.sa, const SaSetting(pitchClass: 5, octave: 4));
      expect(s.musicContext.isClassical, isTrue);

      final old = UserSettings.fromMap(<String, dynamic>{
        'onboarding_seen': true,
        'default_bpm': 90,
      });
      expect(old.musicSystem, MusicSystem.western);
      expect(old.saChosen, isFalse);
      expect(old.themeChoice, ThemeChoice.dark);
      expect(old.localeCode, 'system');
      expect(old.defaultBpm, 90);
    });

    test('hostile stored values are clamped, not trusted', () {
      final s = UserSettings.fromMap(<String, dynamic>{
        'sa_pitch_class': 99,
        'sa_octave': -4,
        'a4_hz': 9000,
        'locale_code': 'xx',
        'theme_choice': 3,
        'last_activity': <String, dynamic>{'location': '', 'at': 'nope'},
      });
      expect(s.saPitchClass, inInclusiveRange(0, 11));
      expect(s.saOctave, SaSetting.minOctave);
      expect(s.a4Hz, 466);
      expect(s.localeCode, 'system');
      expect(s.themeChoice, ThemeChoice.dark);
      expect(s.lastActivity, isNull);
    });

    testWidgets(
      'changing a music setting does not overwrite other screens\' edits',
      (tester) async {
        final (_, store) = await pumpTestApp(
          tester,
          size: const Size(360, 740),
        );
        // Another screen saves a tempo after the controller loaded.
        await store.setString(
          'settings',
          jsonEncode(<String, dynamic>{
            'onboarding_seen': true,
            'default_bpm': 123,
          }),
        );
        await tester.tap(find.text('सा रे ग'));
        await settle(tester);
        final saved = await _stored(store);
        expect(saved['default_bpm'], 123);
        expect(saved['music_system'], 'classical');
      },
    );
  });

  group('registry', () {
    test('registering replaces the placeholder and hands over the context', () {
      final registry = PracticeToolRegistry(
        context: const MusicContext(sa: SaSetting(pitchClass: 4)),
      );
      final tool = _RecordingTool(PracticeToolId.metronome);
      registry.register(tool);
      expect(registry.tool(PracticeToolId.metronome), same(tool));
      expect(tool.contexts.single.sa.pitchClass, 4);
      registry.dispose();
    });

    test('wake lock is held while anything runs and released after', () async {
      final calls = <bool>[];
      final registry = PracticeToolRegistry(
        keepAwake: (v) async => calls.add(v),
      );
      await registry.tool(PracticeToolId.metronome).start();
      await registry.tool(PracticeToolId.tanpura).start();
      expect(calls, <bool>[true], reason: 'one acquire for two tools');
      await registry.tool(PracticeToolId.metronome).stop();
      expect(calls, <bool>[true]);
      await registry.stopAll();
      expect(calls, <bool>[true, false]);
      expect(registry.anyRunning, isFalse);
      registry.dispose();
    });

    test('a failing wake lock never breaks practice', () async {
      final registry = PracticeToolRegistry(
        keepAwake: (v) async => throw StateError('no wakelock here'),
      );
      await registry.tool(PracticeToolId.metronome).start();
      expect(registry.tool(PracticeToolId.metronome).isRunning, isTrue);
      registry.dispose();
    });

    test('toggle starts then stops; context change is pushed once', () async {
      final registry = PracticeToolRegistry();
      await registry.toggle(PracticeToolId.tanpura);
      expect(registry.tool(PracticeToolId.tanpura).isRunning, isTrue);
      await registry.toggle(PracticeToolId.tanpura);
      expect(registry.tool(PracticeToolId.tanpura).isRunning, isFalse);
      var notified = 0;
      registry.addListener(() => notified++);
      const next = MusicContext(system: MusicSystem.classical);
      registry.applyMusicContext(next);
      registry.applyMusicContext(next);
      expect(
        (registry.tool(PracticeToolId.tanpura) as PlaceholderPracticeTool)
            .musicContext,
        next,
      );
      expect(notified, greaterThan(0));
      registry.dispose();
    });
  });
}
