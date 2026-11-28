import 'dart:io';

import 'package:ecosort/app.dart';
import 'package:ecosort/data/lobby_repository.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> advance(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 800));
}

Future<void> openLobby(
  WidgetTester tester, {
  Size size = const Size(393, 830),
  bool newPlayer = false,
  double scale = 1,
  LobbyRepository? repository,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    EcoSortApp(
      repository: repository ?? MockLobbyRepository(newPlayer: newPlayer),
    ),
  );
  await advance(tester);
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await advance(tester);
}

Future<void> closePanel(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await advance(tester);
}

Future<void> loadGameFonts() async {
  for (final (family, file) in [
    ('Outfit', 'Outfit.ttf'),
    ('Barlow Condensed', 'BarlowCondensed-Bold.ttf'),
  ]) {
    final bytes = File('assets/fonts/$file').readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}
