import 'dart:convert';

import 'package:ecosort/app.dart';
import 'package:ecosort/data/local_sorting_progress.dart';
import 'package:ecosort/data/mock_lobby_repository.dart';
import 'package:ecosort/settings/data/local_settings_repository.dart';
import 'package:ecosort/settings/models/app_settings.dart';
import 'package:ecosort/settings/models/settings_defaults.dart';
import 'package:ecosort/settings/models/settings_enums.dart';
import 'package:ecosort/settings/outpost_control_center_flow.dart';
import 'package:ecosort/settings/services/settings_controller.dart';
import 'package:ecosort/waste_catcher/gameplay/pause_views.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemoryProgressStorage implements SortingProgressStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String next) async {
    value = next;
  }
}

void main() {
  group('AppSettings model & serialization', () {
    test('defaults match expected Tideglass Outpost configuration', () {
      const s = SettingsDefaults.initial;
      expect(s.schemaVersion, AppSettings.currentSchemaVersion);
      expect(s.masterAudioEnabled, isTrue);
      expect(s.masterVolume, 0.85);
      expect(s.musicEnabled, isFalse);
      expect(s.musicVolume, 0.70);
      expect(s.sfxEnabled, isTrue);
      expect(s.sfxVolume, 0.85);
      expect(s.interfaceSoundsEnabled, isTrue);
      expect(s.hapticsEnabled, isTrue);
      expect(s.graphicsPreset, GraphicsQualityPreset.balanced);
      expect(s.particlesEnabled, isTrue);
      expect(s.environmentalAnimationsEnabled, isFalse);
      expect(s.interfaceAnimationsEnabled, isTrue);
      expect(s.textScale, TextScaleOption.standard);
      expect(s.highContrastEnabled, isFalse);
      expect(s.reducedMotionEnabled, isFalse);
      expect(s.enhancedWasteIdentification, isFalse);
      expect(s.achievementNotificationsEnabled, isTrue);
      expect(s.rewardNotificationsEnabled, isTrue);
      expect(s.learningRecommendationsEnabled, isTrue);
    });

    test('round-trips JSON and ignores unknown future fields', () {
      final original = SettingsDefaults.initial.copyWith(
        masterVolume: 0.6,
        musicEnabled: true,
        musicVolume: 0.4,
        textScale: TextScaleOption.large,
        highContrastEnabled: true,
      );
      final json = Map<String, dynamic>.from(original.toJson())
        ..['futureSetting'] = 'ignored';
      final restored = AppSettings.fromJson(json);
      expect(restored, original);
    });

    test('handles missing fields, invalid values, clamping, and unknown enums', () {
      final restored = AppSettings.fromJson({
        'masterVolume': 2.5,
        'musicVolume': -0.4,
        'sfxVolume': double.nan,
        'masterAudioEnabled': 'invalid',
        'graphicsPreset': 'ultra_9000',
        'textScale': 'giant',
      });
      expect(restored.masterVolume, 1.0);
      expect(restored.musicVolume, 0.0);
      expect(restored.sfxVolume, 0.85);
      expect(restored.masterAudioEnabled, isTrue);
      expect(restored.graphicsPreset, GraphicsQualityPreset.balanced);
      expect(restored.textScale, TextScaleOption.standard);
    });

    test('graphics presets map cleanly and resolve custom state', () {
      const base = SettingsDefaults.initial;
      final saver = base.applyGraphicsPreset(GraphicsQualityPreset.batterySaver);
      expect(saver.particlesEnabled, isFalse);
      expect(saver.environmentalAnimationsEnabled, isFalse);
      expect(saver.interfaceAnimationsEnabled, isFalse);
      expect(saver.graphicsPreset, GraphicsQualityPreset.batterySaver);

      final high = base.applyGraphicsPreset(GraphicsQualityPreset.highQuality);
      expect(high.particlesEnabled, isTrue);
      expect(high.environmentalAnimationsEnabled, isTrue);
      expect(high.interfaceAnimationsEnabled, isTrue);
      expect(high.graphicsPreset, GraphicsQualityPreset.highQuality);

      final custom = high.copyWith(interfaceAnimationsEnabled: false);
      expect(custom.graphicsPreset, GraphicsQualityPreset.custom);
    });

    test('effective audio volumes obey master mute and channel toggles', () {
      final active = SettingsDefaults.initial.copyWith(
        masterVolume: 0.5,
        musicEnabled: true,
        musicVolume: 0.8,
        sfxVolume: 0.6,
      );
      expect(active.effectiveSfxVolume, closeTo(0.3, 0.001));
      expect(active.effectiveUiVolume, closeTo(0.3, 0.001));
      expect(active.effectiveMusicVolume, closeTo(0.4, 0.001));

      final noUi = active.copyWith(interfaceSoundsEnabled: false);
      expect(noUi.effectiveUiVolume, 0.0);
      expect(noUi.effectiveSfxVolume, closeTo(0.3, 0.001));

      final muted = active.copyWith(masterAudioEnabled: false);
      expect(muted.effectiveSfxVolume, 0.0);
      expect(muted.effectiveUiVolume, 0.0);
      expect(muted.effectiveMusicVolume, 0.0);
    });
  });

  group('LocalSettingsRepository & SettingsController', () {
    test('persists, restores, and resets defaults without touching progress', () async {
      final storage = InMemorySettingsStorage();
      final progressStorage = _InMemoryProgressStorage();
      final progress = LocalSortingProgress(progressStorage);
      await progress.savePlayerProfile(displayName: 'Mika', avatarId: 'kai');

      final repo = LocalSettingsRepository(
        storage,
        syncLegacyPreferences: false,
      );
      final controller = SettingsController(repo);
      await controller.load();

      await controller.update(
        (s) => s.copyWith(
          masterVolume: 0.45,
          highContrastEnabled: true,
          textScale: TextScaleOption.extraLarge,
        ),
      );

      // Reconstruct from storage
      final controller2 = SettingsController(repo);
      await controller2.load();
      expect(controller2.state.masterVolume, 0.45);
      expect(controller2.state.highContrastEnabled, isTrue);
      expect(controller2.state.textScale, TextScaleOption.extraLarge);

      // Restore defaults
      final ok = await controller2.restoreDefaults();
      expect(ok, isTrue);
      expect(controller2.state.masterVolume, 0.85);
      expect(controller2.state.highContrastEnabled, isFalse);
      expect(controller2.state.textScale, TextScaleOption.standard);

      // Verify player profile in LocalSortingProgress is untouched
      final profile = await progress.readPlayerProfile();
      expect(profile?.displayName, 'Mika');
      expect(profile?.avatarId, 'kai');

      controller.dispose();
      controller2.dispose();
    });

    test('handles corrupt JSON safely by falling back to defaults', () async {
      final storage = InMemorySettingsStorage();
      await storage.write('{not valid json');
      final repo = LocalSettingsRepository(
        storage,
        syncLegacyPreferences: false,
      );
      final loaded = await repo.load();
      expect(loaded, SettingsDefaults.initial);
    });

    test('SortingAudio syncs bidirectionally with AppSettings', () {
      final audio = SortingAudio();
      final s = SettingsDefaults.initial.copyWith(
        masterVolume: 0.5,
        musicEnabled: true,
        musicVolume: 0.6,
        reducedMotionEnabled: true,
      );
      audio.syncFromSettings(s);
      expect(audio.masterVolume, 0.5);
      expect(audio.music, isTrue);
      expect(audio.effectiveMusicVolume, closeTo(0.3, 0.001));
      expect(audio.reducedMotion, isTrue);

      audio.haptics = false;
      final updated = audio.applyToSettings(s);
      expect(updated.hapticsEnabled, isFalse);
      expect(updated.musicEnabled, isTrue);
    });
  });

  group('Outpost Control Center Widget & Integration Tests', () {
    testWidgets('opens from Home and navigates all 8 categories cleanly', (
      tester,
    ) async {
      final settingsStorage = InMemorySettingsStorage();
      final controller = SettingsController(
        LocalSettingsRepository(settingsStorage, syncLegacyPreferences: false),
      );
      await controller.load();

      await tester.pumpWidget(
        EcoSortApp(
          repository: MockLobbyRepository(
            sortingProgress: LocalSortingProgress(_InMemoryProgressStorage()),
          ),
          settingsController: controller,
        ),
      );
      await tester.pumpAndSettle();

      // Open from Home HUD
      await tester.tap(find.byKey(const ValueKey('lobby-settings-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Outpost Control Center'), findsOneWidget);

      // Visit each category and return
      for (final key in [
        'cat-audio',
        'cat-graphics',
        'cat-gameplay',
        'cat-accessibility',
        'cat-notifications',
        'cat-data-storage',
        'cat-help',
        'cat-about',
      ]) {
        final finder = find.byKey(ValueKey(key));
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(finder);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('settings-back-btn')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('control-center-list')),
          findsOneWidget,
        );
      }

      // Return to Home
      final backBtn = find.byKey(const ValueKey('settings-back-btn'));
      await tester.scrollUntilVisible(
        backBtn,
        -250,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('control-center-list')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(backBtn);
      await tester.pumpAndSettle();
      await tester.tap(backBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('lobby-settings-btn')), findsOneWidget);
      controller.dispose();
    });

    testWidgets('opens from Profile HQ and restores defaults with confirmation', (
      tester,
    ) async {
      final controller = SettingsController(
        LocalSettingsRepository(
          InMemorySettingsStorage(),
          syncLegacyPreferences: false,
        ),
      );
      await controller.load();
      await controller.update(
        (s) => s.copyWith(highContrastEnabled: true, musicEnabled: true),
      );

      await tester.pumpWidget(
        EcoSortApp(
          repository: MockLobbyRepository(
            sortingProgress: LocalSortingProgress(_InMemoryProgressStorage()),
          ),
          settingsController: controller,
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Profile tab
      await tester.tap(find.byKey(const ValueKey('nav-profile')));
      await tester.pumpAndSettle();

      final hqSettings = find.byKey(const ValueKey('hq-nav-settings'));
      await tester.scrollUntilVisible(
        hqSettings,
        240,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('profile-hq-list')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(hqSettings);
      await tester.pumpAndSettle();
      expect(find.text('Outpost Control Center'), findsOneWidget);

      // Scroll to Restore Default Preferences
      final restoreBtn = find.byKey(const ValueKey('restore-defaults-btn'));
      await tester.scrollUntilVisible(
        restoreBtn,
        250,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('control-center-list')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(restoreBtn);
      await tester.pumpAndSettle();
      await tester.tap(restoreBtn);
      await tester.pumpAndSettle();

      // Cancel first
      await tester.tap(find.byKey(const ValueKey('restore-defaults-cancel')));
      await tester.pumpAndSettle();
      expect(controller.state.highContrastEnabled, isTrue);

      // Confirm reset
      await tester.tap(restoreBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('restore-defaults-confirm')));
      await tester.pumpAndSettle();
      expect(controller.state.highContrastEnabled, isFalse);
      expect(controller.state.musicEnabled, isFalse);
      controller.dispose();
    });

    testWidgets('compact 320x568 layout with 1.3x text scale has no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = SettingsController(
        LocalSettingsRepository(
          InMemorySettingsStorage(),
          syncLegacyPreferences: false,
        ),
        initialSettings: SettingsDefaults.initial.copyWith(
          textScale: TextScaleOption.extraLarge,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: OutpostControlCenterFlow(
            storage: InMemorySettingsStorage(),
            controller: controller,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Outpost Control Center'), findsOneWidget);
      controller.dispose();
    });

    testWidgets('PauseSettingsView syncs changes to SettingsController', (
      tester,
    ) async {
      final controller = SettingsController(
        LocalSettingsRepository(
          InMemorySettingsStorage(),
          syncLegacyPreferences: false,
        ),
      );
      final audio = SortingAudio();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsScope(
              controller: controller,
              child: SingleChildScrollView(
                child: PauseSettingsView(
                  audio: audio,
                  onSettingsChanged: () {},
                  onBack: () {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.byKey(const ValueKey('setting-reduced-motion'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: toggle, matching: find.byType(Switch)),
      );
      await tester.pumpAndSettle();
      expect(controller.state.reducedMotionEnabled, isTrue);
      expect(audio.reducedMotion, isTrue);
      controller.dispose();
    });

    test('serialized JSON envelope keys remain valid', () {
      final raw = jsonEncode(SettingsDefaults.initial.toJson());
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(decoded['schemaVersion'], 1);
      expect(decoded['graphicsPreset'], 'balanced');
    });
  });
}
