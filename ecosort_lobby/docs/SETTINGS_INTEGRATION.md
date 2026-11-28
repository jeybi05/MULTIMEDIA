# EcoSort — Tideglass Outpost · Settings Integration & Architecture

**Phase:** Phase 16 — Outpost Control Center  
**Module:** `lib/settings/`

---

## 1. Architecture Overview

The Outpost Control Center provides a centralized, reactive, and persistent application configuration system across EcoSort.

- **Models (`lib/settings/models/`):**
  - `AppSettings` (`app_settings.dart`): Immutable settings state with schema version `1`, audio/haptic preferences, graphics presets & individual visual toggles, gameplay guidance & confirmation preferences, accessibility accommodations, and in-app notification preferences.
  - `SettingsEnums` (`settings_enums.dart`): `GraphicsQualityPreset` (`batterySaver`, `balanced`, `highQuality`, `custom`) and `TextScaleOption` (`standard` 100%, `large` 115%, `extraLarge` 130%).
  - `SettingsDefaults` (`settings_defaults.dart`): Authoritative default configuration (`const AppSettings()`).
- **Persistence (`lib/settings/data/`):**
  - `SettingsRepository` / `LocalSettingsRepository`: Stores serialized JSON in Android `SharedPreferences("ecosort-local")` under `app-settings-<profile>` via `MethodChannel('ecosort/local')`, completely isolated from `campaign-<profile>` progression receipts, XP, stars, archive discoveries, and achievements.
  - Legacy migration: On first load without an `app-settings-*` entry, reads legacy `readPreferences` (`sound`, `music`, `haptics`, `masterSound`, `reducedMotion`) and keeps `writePreferences` synchronized.
- **Reactive State (`lib/settings/services/`):**
  - `SettingsController` (`ChangeNotifier`) + `SettingsScope` (`InheritedNotifier`): Broadcasts preference updates immediately across `EcoSortApp`, `LobbyScreen`, `TideglassArtwork`, `SortingAudio`, and all three games without restarting the app.
  - Slider updates are debounced (`180ms`) before writing to disk while updating UI and audio state immediately.

---

## 2. Audio & Graphics Integration

- **Audio (`SortingAudio` + `MainActivity.kt`):**
  - `effectiveSfxVolume = masterAudioEnabled && sfxEnabled ? masterVolume * sfxVolume : 0.0`
  - `effectiveUiVolume = masterAudioEnabled && sfxEnabled && interfaceSoundsEnabled ? masterVolume * sfxVolume : 0.0`
  - `effectiveMusicVolume = masterAudioEnabled && musicEnabled ? masterVolume * musicVolume : 0.0`
  - `MainActivity.kt` scales `SoundPool.play` (`0.75f * volume`) and `MediaPlayer.setVolume` (`0.28f * volume`), and exposes `setMusicVolume` for live preview slider updates.
- **Graphics Presets:**
  - `Battery Saver`: `particles = false`, `environmentalAnimations = false`, `interfaceAnimations = false`
  - `Balanced`: `particles = true`, `environmentalAnimations = false`, `interfaceAnimations = true`
  - `High Quality`: `particles = true`, `environmentalAnimations = true`, `interfaceAnimations = true`
  - `Custom`: Automatically resolved when individual visual toggles differ from the three presets.
  - Gameplay physics, falling speeds, maze movement, quiz timers, lives, and scoring are never altered.

---

## 3. Future Backend Synchronization Policy

When connecting to the shared backend in a future phase, settings should be partitioned by ownership:

| Preference | Ownership | Sync Policy |
| --- | --- | --- |
| `masterVolume`, `musicVolume`, `sfxVolume`, `hapticsEnabled` | Device-local | Never overwrite across devices |
| `graphicsPreset`, `particlesEnabled`, `environmentalAnimationsEnabled`, `interfaceAnimationsEnabled` | Device-local | Hardware-dependent; keep per device |
| `textScale`, `highContrastEnabled`, `reducedMotionEnabled`, `enhancedWasteIdentification` | Device-local (with optional profile backup) | Respect local OS accessibility first |
| `tutorialGuidanceEnabled`, `contextualHintsEnabled`, `sortingFeedbackEnabled`, `confirmExitMission`, `confirmRestartMission` | Account-level | Safe to sync per player account |
| `achievementNotificationsEnabled`, `rewardNotificationsEnabled`, `learningRecommendationsEnabled` | Account-level | Sync per player account |
