import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sursaar/core/app.dart';
import 'package:sursaar/core/routing/app_router.dart';
import 'package:sursaar/data/content/chord_library.dart';
import 'package:sursaar/data/local/local_store.dart';
import 'package:sursaar/music/practice_tool.dart';

/// Pumps the whole app at [route] with an offline content client.
Future<(GoRouter, InMemoryLocalStore)> pumpTestApp(
  WidgetTester tester, {
  String route = '/home',
  Size size = const Size(1400, 900),
  bool onboardingSeen = true,

  /// Extra stored settings, e.g. `{'locale_code': 'hi', 'theme_choice': 'stage'}`.
  Map<String, dynamic> settings = const <String, dynamic>{},
  double textScale = 1,
  PracticeToolRegistry? tools,

  /// Wraps the app in a [RepaintBoundary] with this key (screenshots).
  Key? boundaryKey,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // A previous app in the same test must be disposed, not updated in place.
  await tester.pumpWidget(const SizedBox());
  // Asset futures cached by a previous test belong to its fake-async zone.
  rootBundle.clear();
  final store = InMemoryLocalStore();
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  if (onboardingSeen || settings.isNotEmpty) {
    await store.setString(
      'settings',
      jsonEncode(<String, dynamic>{
        if (onboardingSeen) 'onboarding_seen': true,
        ...settings,
      }),
    );
  }
  final router = AppRouter.createRouter(initialLocation: route);
  final app = App(
    store: store,
    chordLibrary: await ChordLibrary.loadFromAsset(),
    httpClient: MockClient((_) async => http.Response('offline', 503)),
    router: router,
    tools: tools,
  );
  await tester.pumpWidget(
    boundaryKey == null ? app : RepaintBoundary(key: boundaryKey, child: app),
  );
  await settle(tester);
  return (router, store);
}

Future<void> settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 20),
);
