import 'package:ecosort/waste_catcher/gameplay/pause_views.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_game_screen.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_overlays.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_support.dart';

Future<void> _launchLevel3(WidgetTester tester) async {
  await openLobby(tester);
  await tapKey(tester, 'station-catcher');
  await tapKey(tester, 'depot-launch');
  expect(find.byType(SortingGameScreen), findsOneWidget);
  for (var i = 0; i < 20 && find.text('SHIFT BEGINS').evaluate().isEmpty; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets(
    'Pause screen displays live mission info, secondary views, cancel/confirm restart & exit, and preserves progression',
    (tester) async {
      await _launchLevel3(tester);

      // Pause active gameplay
      await tapKey(tester, 'pause-sorting');
      expect(find.byType(ShiftPause), findsOneWidget);
      expect(find.text('Shift paused'), findsOneWidget);
      expect(find.text('WASTE CATCHER · DEPOT TRAINING'), findsOneWidget);
      expect(find.text('Level 3 · Waste Challenge'), findsOneWidget);
      expect(find.text('PAUSED'), findsOneWidget);

      // Open How to Play quick reference & return
      await tapKey(tester, 'how-to-play-sorting');
      expect(find.byType(PauseHowToPlayView), findsOneWidget);
      expect(find.text('HOW TO PLAY'), findsOneWidget);
      await tapKey(tester, 'back-from-how-to-play');
      expect(find.byType(PauseMainMenu), findsOneWidget);

      // Open Settings, toggle Reduced Motion & Master Sound, & return
      await tapKey(tester, 'settings-sorting');
      expect(find.byType(PauseSettingsView), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('setting-reduced-motion')),
          matching: find.byType(Switch),
        ),
      );
      await tester.pump();
      await tapKey(tester, 'back-from-settings');
      expect(find.byType(PauseMainMenu), findsOneWidget);

      // Restart confirmation -> Cancel preserves paused session
      await tapKey(tester, 'restart-sorting');
      expect(find.text('Restart level?'), findsOneWidget);
      await tapKey(tester, 'cancel-restart-sorting');
      expect(find.byType(PauseMainMenu), findsOneWidget);

      // Restart confirmation -> Confirm resets attempt into countdown
      await tapKey(tester, 'restart-sorting');
      await tapKey(tester, 'confirm-restart-sorting');
      expect(find.byType(ShiftPause), findsNothing);
      for (var i = 0; i < 20 && find.text('SHIFT BEGINS').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 100));

      // Pause -> Resume triggers 3s resume countdown ('RESUMING SHIFT')
      await tapKey(tester, 'pause-sorting');
      await tapKey(tester, 'resume-sorting');
      expect(find.byType(ShiftPause), findsNothing);
      expect(find.text('RESUMING SHIFT'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('RESUMING SHIFT'), findsNothing);

      // Android back button opens pause, then steps back from Exit Confirm, then Exit Confirm leaves
      await tester.binding.handlePopRoute();
      await advance(tester);
      expect(find.byType(ShiftPause), findsOneWidget);

      await tapKey(tester, 'exit-sorting');
      expect(find.text('Exit level?'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await advance(tester);
      expect(find.byType(PauseMainMenu), findsOneWidget);

      await tapKey(tester, 'exit-sorting');
      await tapKey(tester, 'confirm-exit-sorting');
      await advance(tester);
      expect(find.byType(SortingGameScreen), findsNothing);
      expect(find.text('2 / 20'), findsOneWidget);
      expect(find.text('6 / 60'), findsOneWidget);
    },
  );

  testWidgets(
    'Backgrounding active gameplay pauses and returning does not auto-resume',
    (tester) async {
      await _launchLevel3(tester);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await advance(tester);
      expect(find.byType(ShiftPause), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await advance(tester);
      expect(find.byType(ShiftPause), findsOneWidget);
    },
  );
}
