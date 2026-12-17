import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sursaar/core/theme/app_palette.dart';
import 'package:sursaar/core/theme/app_theme.dart';
import 'package:sursaar/music/music_context.dart';
import 'package:sursaar/music/practice_tool.dart';
import 'package:sursaar/screens/shell/practice_dock.dart';

/// Pumps the dock and the running strip on their own, with no router, so the
/// widget is tested exactly as the shell uses it.
Future<void> pumpDock(
  WidgetTester tester, {
  required AppPalette palette,
  required Locale locale,
  required PracticeToolRegistry registry,
  required Size size,
  double textScale = 1,
  MusicSystem system = MusicSystem.western,
  PracticeToolId? selected,
  ValueChanged<PracticeToolId>? onOpen,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final vertical = size.width > size.height;
  final dock = PracticeDock(
    registry: registry,
    system: system,
    selected: selected,
    onOpen: onOpen ?? (_) {},
    axis: vertical ? Axis.vertical : Axis.horizontal,
  );
  final strip = RunningStrip(
    registry: registry,
    system: system,
    onOpen: onOpen ?? (_) {},
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.fromPalette(palette),
      locale: locale,
      supportedLocales: const <Locale>[Locale('en'), Locale('hi')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: vertical
            ? Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        const Expanded(child: SizedBox()),
                        strip,
                      ],
                    ),
                  ),
                  dock,
                ],
              )
            : Column(
                children: <Widget>[
                  const Expanded(child: SizedBox()),
                  strip,
                  dock,
                ],
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final palettes = <AppPalette>[
    AppPalette.dark,
    AppPalette.stage,
    AppPalette.light,
  ];
  final locales = <Locale>[const Locale('en'), const Locale('hi')];
  final scales = <double>[1.0, 1.4];
  final sizes = <String, Size>{
    'portrait phone': const Size(360, 740),
    'small phone': const Size(320, 568),
    'landscape phone': const Size(740, 360),
    'short landscape': const Size(640, 320),
  };

  for (final palette in palettes) {
    for (final locale in locales) {
      for (final scale in scales) {
        for (final size in sizes.entries) {
          testWidgets(
            'dock: ${palette.name} ${locale.languageCode} ${scale}x ${size.key}: '
            'no overflow, every target 48dp or more',
            (tester) async {
              final registry = PracticeToolRegistry();
              addTearDown(registry.dispose);
              // Worst case for the strip: two tools running at once.
              await registry.tool(PracticeToolId.metronome).start();
              await registry.tool(PracticeToolId.tanpura).start();
              await pumpDock(
                tester,
                palette: palette,
                locale: locale,
                registry: registry,
                size: size.value,
                textScale: scale,
                selected: PracticeToolId.chords,
              );
              expect(tester.takeException(), isNull);

              final buttons = find.byType(DockButton);
              expect(buttons, findsNWidgets(5));
              for (final element in buttons.evaluate()) {
                final box = element.renderObject! as RenderBox;
                // The InkWell inside the button is the touch target.
                final rect = box.localToGlobal(Offset.zero) & box.size;
                expect(
                  rect.height,
                  greaterThanOrEqualTo(48),
                  reason: 'button height ${rect.height}',
                );
                expect(
                  rect.width,
                  greaterThanOrEqualTo(48),
                  reason: 'button width ${rect.width}',
                );
              }
              // Every stop control is an InkWell of at least 48dp.
              for (final icon in find.byIcon(Icons.stop_rounded).evaluate()) {
                final ink = find.ancestor(
                  of: find.byWidget(icon.widget),
                  matching: find.byType(InkWell),
                );
                final box = tester.getSize(ink.first);
                expect(box.shortestSide, greaterThanOrEqualTo(48));
              }
            },
          );
        }
      }
    }
  }

  group('dock behaviour', () {
    testWidgets('transport tools toggle in place, others open', (tester) async {
      final registry = PracticeToolRegistry();
      addTearDown(registry.dispose);
      final opened = <PracticeToolId>[];
      await pumpDock(
        tester,
        palette: AppPalette.dark,
        locale: const Locale('en'),
        registry: registry,
        size: const Size(360, 740),
        onOpen: opened.add,
      );

      expect(find.text('Beat'), findsOneWidget);
      await tester.tap(find.text('Beat'));
      await tester.pump();
      expect(registry.tool(PracticeToolId.metronome).isRunning, isTrue);
      expect(opened, isEmpty, reason: 'starting does not navigate');
      // The strip now names it and shows its summary.
      expect(find.text('Metronome'), findsOneWidget);
      expect(find.text('80 BPM'), findsOneWidget);

      await tester.tap(find.text('Chords'));
      await tester.pump();
      expect(opened, <PracticeToolId>[PracticeToolId.chords]);
      expect(registry.tool(PracticeToolId.chords).isRunning, isFalse);

      await tester.tap(find.text('Tune'));
      await tester.pump();
      expect(opened.last, PracticeToolId.tuner);
    });

    testWidgets('the strip stops a tool without navigating', (tester) async {
      final registry = PracticeToolRegistry();
      addTearDown(registry.dispose);
      final opened = <PracticeToolId>[];
      await registry.tool(PracticeToolId.tanpura).start();
      await pumpDock(
        tester,
        palette: AppPalette.dark,
        locale: const Locale('en'),
        registry: registry,
        size: const Size(360, 740),
        onOpen: opened.add,
      );
      expect(find.byType(RunningStrip), findsOneWidget);
      expect(find.text('Sa C'), findsNothing, reason: 'Western shows the note');
      await tester.tap(find.bySemanticsLabel('Stop Tanpura'));
      await tester.pump();
      expect(registry.tool(PracticeToolId.tanpura).isRunning, isFalse);
      expect(opened, isEmpty);
      // The strip collapses once nothing is running.
      expect(
        find.text('Tanpura'),
        findsOneWidget,
        reason: 'only the dock label',
      );
    });

    testWidgets('long press on a transport tool opens its screen', (
      tester,
    ) async {
      final registry = PracticeToolRegistry();
      addTearDown(registry.dispose);
      final opened = <PracticeToolId>[];
      await pumpDock(
        tester,
        palette: AppPalette.dark,
        locale: const Locale('en'),
        registry: registry,
        size: const Size(360, 740),
        onOpen: opened.add,
      );
      await tester.longPress(find.text('Tanpura'));
      await tester.pump();
      expect(opened, <PracticeToolId>[PracticeToolId.tanpura]);
      expect(registry.tool(PracticeToolId.tanpura).isRunning, isFalse);
    });

    testWidgets('labels follow the system and the language', (tester) async {
      final registry = PracticeToolRegistry();
      addTearDown(registry.dispose);
      await pumpDock(
        tester,
        palette: AppPalette.dark,
        locale: const Locale('en'),
        registry: registry,
        size: const Size(360, 740),
        system: MusicSystem.classical,
      );
      expect(find.text('Taal'), findsOneWidget);
      expect(find.text('Beat'), findsNothing);

      await pumpDock(
        tester,
        palette: AppPalette.stage,
        locale: const Locale('hi'),
        registry: registry,
        size: const Size(360, 740),
      );
      expect(find.text('बीट'), findsOneWidget);
      expect(find.text('तानपुरा'), findsOneWidget);
      expect(find.text('कॉर्ड'), findsOneWidget);
    });

    testWidgets('a running tool is announced and toggled for screen readers', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final registry = PracticeToolRegistry();
      addTearDown(registry.dispose);
      await registry.tool(PracticeToolId.metronome).start();
      await pumpDock(
        tester,
        palette: AppPalette.dark,
        locale: const Locale('en'),
        registry: registry,
        size: const Size(360, 740),
      );
      final node = tester.getSemantics(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Metronome' &&
              w.properties.toggled != null,
        ),
      );
      expect(node.flagsCollection.isToggled, Tristate.isTrue);
      handle.dispose();
    });
  });
}
