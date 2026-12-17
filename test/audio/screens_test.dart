import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sursaar/audio/controllers/practice_tools.dart';
import 'package:sursaar/data/content/chord_library.dart';
import 'package:sursaar/music/music_context.dart';
import 'package:sursaar/music/taal.dart';
import 'package:sursaar/screens/chords/chords_screen.dart';
import 'package:sursaar/screens/metronome/metronome_screen.dart';
import 'package:sursaar/screens/patterns/patterns_screen.dart';
import 'package:sursaar/screens/tanpura/tanpura_screen.dart';
import 'package:sursaar/screens/tuner/tuner_screen.dart';

import 'controllers_test.dart' show FakeMic, FakeWake;
import 'fake_backend.dart';
import 'music_test.dart' show loadLibrary;

Widget app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  supportedLocales: const <Locale>[Locale('en'), Locale('hi')],
  theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
  home: child,
);

void main() {
  late PracticeTools tools;
  late FakeBackend backend;
  late ChordLibrary library;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    backend = FakeBackend();
    tools = PracticeTools(backend: backend, wakeLock: FakeWake());
    library = loadLibrary();
  });
  tearDown(() => tools.dispose());

  void bigScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('metronome: shows a taal cycle with sam marked', (tester) async {
    bigScreen(tester);
    await tester.pumpWidget(app(MetronomeScreen(tools: tools)));
    await tester.tap(
      find.text('Teental (16)'.replaceAll(' (16)', ' (16)')).first,
    );
    await tester.pump();
    expect(tools.metronome.meter.id, 'teental');
    expect(find.text('X'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Dhin'), findsNWidgets(6));
  });

  testWidgets('metronome keeps running after its screen is gone', (
    tester,
  ) async {
    bigScreen(tester);
    await tester.pumpWidget(app(MetronomeScreen(tools: tools)));
    await tester.runAsync(() async {
      await tools.metronome.start();
    });
    await tester.pumpWidget(app(const Scaffold(body: Text('chord library'))));
    expect(tools.metronome.running, isTrue);
    tools.metronome.stop();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('metronome: tap tempo and subdivision controls respond', (
    tester,
  ) async {
    bigScreen(tester);
    await tester.pumpWidget(app(MetronomeScreen(tools: tools)));
    await tester.tap(find.text('Triplets'));
    await tester.pump();
    expect(tools.metronome.subdivision, 3);
    await tester.tap(find.text('2 bars'));
    await tester.pump();
    expect(tools.metronome.countInBars, 2);
    await tester.tap(find.byTooltip('+5'));
    await tester.pump();
    expect(tools.metronome.bpm, 105);
  });

  testWidgets('metronome in Hindi', (tester) async {
    bigScreen(tester);
    await tester.pumpWidget(
      app(MetronomeScreen(tools: tools), locale: const Locale('hi')),
    );
    expect(find.text('मेट्रोनोम'), findsOneWidget);
    expect(find.text('ताल'), findsOneWidget);
  });

  testWidgets('tanpura: Sa picker and the swara switch drive the shared Sa', (
    tester,
  ) async {
    bigScreen(tester);
    await tester.pumpWidget(app(TanpuraScreen(tools: tools)));
    await tester.tap(find.text('D').first);
    await tester.pump();
    expect(tools.sa.context.sa.pitchClass, 2);
    await tester.tap(find.text('Swara'));
    await tester.pump();
    expect(tools.sa.system, MusicSystem.classical);
    expect(find.text('Pa (pancham)'), findsOneWidget);
    await tester.tap(find.text('Ma (madhyam)'));
    await tester.pump();
    expect(tools.tanpura.side.name, 'ma');
  });

  testWidgets('tuner: tuning chips and strings', (tester) async {
    bigScreen(tester);
    final mic = FakeMic();
    await tester.pumpWidget(app(TunerScreen(audioService: mic, tools: tools)));
    expect(find.text('Chromatic'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Drop D'),
      find.byType(ListView).at(1),
      const Offset(-150, 0),
    );
    await tester.tap(find.text('Drop D'));
    await tester.pump();
    expect(find.text('D'), findsWidgets);
    await tester.tap(find.text('Start listening'));
    await tester.pump();
    await tester.pump();
    expect(mic.running, isTrue);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('chords: shapes up the neck, tones in both vocabularies', (
    tester,
  ) async {
    bigScreen(tester);
    await tester.pumpWidget(app(ChordsScreen(tools: tools, library: library)));
    await tester.pump();
    expect(find.text('Open chord'), findsOneWidget);
    expect(find.textContaining('barre'), findsWidgets);
    tools.sa.setSystem(MusicSystem.classical);
    await tester.pump();
    expect(find.textContaining('Sa'), findsWidgets);
    // Capo helper
    await tester.tap(find.byIcon(Icons.add_circle_outline).first);
    await tester.pump();
    expect(tools.sa.capo, 1);
    await tester.enterText(find.byType(TextField), 'Bb F Gm Eb');
    await tester.pump();
    expect(find.textContaining('Capo 3'), findsOneWidget);
  });

  testWidgets('fretboard labels follow Sa and the system', (tester) async {
    bigScreen(tester);
    await tester.pumpWidget(
      app(ChordsScreen(tools: tools, library: library, initialTab: 1)),
    );
    await tester.pump();
    await tester.tap(find.text('Swara'));
    await tester.pump();
    expect(tools.sa.label(48), 'Sa'); // C3 is Sa by default
    expect(tools.sa.label(55), 'Pa');
    expect(tester.takeException(), isNull);
  });

  testWidgets('patterns: plays a pattern over a progression', (tester) async {
    bigScreen(tester);
    await tester.pumpWidget(
      app(PatternsScreen(tools: tools, library: library)),
    );
    await tester.pump();
    expect(find.text('Campfire (D DU UDU)'), findsOneWidget);
    await tester.runAsync(
      () => tester.tap(find.byIcon(Icons.play_arrow_rounded)),
    );
    await waitFor(tester, () => tools.metronome.running);
    expect(tools.metronome.running, isTrue);
    expect(tools.metronome.strum, isNotNull);
    expect(tools.metronome.meter.id, Meters.fourFour.id);
    tools.metronome.stop();
    await tester.pumpWidget(const SizedBox());
  });
}

/// Waits for [ready] instead of sleeping a fixed time.
///
/// Starting a tool is asynchronous -- it wakes the audio backend before the
/// scheduler runs -- so a flat delay is a race that a loaded machine loses.
/// One of these slept 50 ms, passed on a quiet laptop, and failed in CI.
Future<void> waitFor(
  WidgetTester tester,
  bool Function() ready, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final Stopwatch clock = Stopwatch()..start();
  while (!ready() && clock.elapsed < timeout) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
}
