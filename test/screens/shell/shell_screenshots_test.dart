// Screenshots of the shell, drawn by the app itself.
//
//     SHELL_SHOTS_DIR=/some/dir flutter test test/screens/shell/shell_screenshots_test.dart
//
// writes PNGs there. Without the variable the test only checks that every
// scene builds, so CI never depends on fonts or pixels.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sursaar/music/practice_tool.dart';
import 'package:sursaar/screens/shell/app_shell_screen.dart';

import '../test_app.dart';

Future<void> _loadFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  ByteData read(String path) =>
      ByteData.sublistView(File(path).readAsBytesSync());
  final regular = read('tools/branding/fonts/Poppins-Regular.ttf');
  final semiBold = read('tools/branding/fonts/Poppins-SemiBold.ttf');
  Future<void> register(String family, ByteData font) async {
    final loader = FontLoader(family)..addFont(Future<ByteData>.value(font));
    await loader.load();
  }

  for (var weight = 100; weight <= 900; weight += 100) {
    final font = weight >= 600 ? semiBold : regular;
    final upright = weight == 400 ? 'regular' : '$weight';
    final italic = weight == 400 ? 'italic' : '${weight}italic';
    await register('Poppins_$upright', font);
    await register('Poppins_$italic', font);
  }
  await register('Poppins', regular);
  await register('Roboto', regular);
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

class _Scene {
  const _Scene(
    this.name,
    this.size,
    this.route,
    this.settings, {
    this.running = const <PracticeToolId>[],
    this.openSheet = false,
    this.onboarding = false,
  });

  final String name;
  final Size size;
  final String route;
  final Map<String, dynamic> settings;
  final List<PracticeToolId> running;
  final bool openSheet;
  final bool onboarding;
}

void main() {
  final outDir = Platform.environment['SHELL_SHOTS_DIR'];

  setUpAll(() async {
    if (outDir != null) await _loadFonts();
  });

  const scenes = <_Scene>[
    _Scene('01-home-dark-portrait', Size(390, 844), '/home', <String, dynamic>{
      'sa_chosen': true,
      'sa_pitch_class': 2,
    }),
    _Scene(
      '02-home-classical-metronome-tanpura-running',
      Size(390, 844),
      '/home',
      <String, dynamic>{
        'sa_chosen': true,
        'sa_pitch_class': 2,
        'music_system': 'classical',
        'last_activity': <String, dynamic>{
          'location': '/practice/adhoc?chords=G,C,D',
          'at': '2026-12-17T10:00:00Z',
        },
      },
      running: <PracticeToolId>[
        PracticeToolId.metronome,
        PracticeToolId.tanpura,
      ],
    ),
    _Scene(
      '03-home-stage-hindi',
      Size(390, 844),
      '/home',
      <String, dynamic>{
        'theme_choice': 'stage',
        'locale_code': 'hi',
        'music_system': 'classical',
        'sa_chosen': true,
        'sa_pitch_class': 9,
      },
      running: <PracticeToolId>[PracticeToolId.tanpura],
    ),
    _Scene(
      '04-landscape-dock-on-the-right',
      Size(844, 390),
      '/metronome',
      <String, dynamic>{'sa_chosen': true},
      running: <PracticeToolId>[PracticeToolId.metronome],
    ),
    _Scene(
      '05-music-settings-sheet',
      Size(390, 844),
      '/home',
      <String, dynamic>{'sa_chosen': true, 'sa_pitch_class': 7},
      openSheet: true,
    ),
    _Scene(
      '06-onboarding-sa',
      Size(390, 844),
      '/onboarding',
      <String, dynamic>{},
      onboarding: true,
    ),
    _Scene('07-tablet-wide', Size(1180, 820), '/home', <String, dynamic>{
      'sa_chosen': true,
    }),
  ];

  for (final scene in scenes) {
    testWidgets('scene ${scene.name} builds', (tester) async {
      final registry = PracticeToolRegistry();
      addTearDown(registry.dispose);
      for (final id in scene.running) {
        await registry.tool(id).start();
      }
      final key = GlobalKey();
      await pumpTestApp(
        tester,
        route: scene.route,
        size: scene.size,
        settings: scene.settings,
        onboardingSeen: !scene.onboarding,
        tools: registry,
        boundaryKey: key,
      );
      if (scene.openSheet) {
        await tester.tap(find.byType(SaChipButton));
        await settle(tester);
      }
      if (scene.onboarding) {
        await tester.tap(find.text('Next'));
        await settle(tester);
        await tester.tap(find.text('Next'));
        await settle(tester);
      }
      expect(tester.takeException(), isNull);
      if (outDir == null) return;
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(outDir).createSync(recursive: true);
        File(
          '$outDir/${scene.name}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    });
  }
}
