# EcoSort

EcoSort is a native Flutter Android game about waste segregation and recycling. The **Tideglass Outpost** lobby and Games screen introduce Waste Catcher, Maze Waste Sorting, and Eco Quiz. The Sorting Depot campaign lets players inspect Waste Catcher levels and their shared progression.

## Run it on Android

See the [Phase 18L data and recovery guide](../supabase/phase-18l-offline-sync.md) for account storage, offline sync, and the rollout test.

Use Flutter with Dart 3.13.7 or later in the 3.x series, an Android SDK, and an Android phone or emulator. From the project folder, run:

```sh
flutter pub get
flutter devices
flutter run -d <android-device-id>
```

The default mock player has five cleared levels and continues at Waste Catcher Level 3. To see the first-time player experience, start with:

```sh
flutter run -d <android-device-id> --dart-define=ECOSORT_NEW_PLAYER=true
```

## Explore the lobby

- Tap the Sorting Depot landmark or choose **Play** or **Continue** for Waste Catcher in Games to open the 20-level, 4-stage campaign (`Depot Training`, `Coastal Cleanup`, `Industrial Rush`, `Eco Mastery`). Home recommendations for Waste Catcher open the same route at the recommended level.
- Select a depot node to see its learning objectives, access status, level parameters, and records. **How to Play** opens the nine-stage interactive drag-and-drop training session. **Play Level** and **Replay Level** launch the playable `SortingGameScreen` shift.
- In training and active gameplay, waste items fall automatically from above while the four bins (`Biodegradable`, `Recyclable`, `Residual`, `Special Waste`) remain stationary. Touch and hold a falling item (only that item pauses while other items and the timer continue), drag it to the matching bin, and release it inside the opening. Use **Skip Tutorial** to launch the selected available level directly.
- Tap **Living Maze** or **Field Laboratory** to open their 20-level campaigns.
- Tap **Guide** in the bottom navigation to open the **Eco Archive** interactive waste encyclopedia, classification library, specimen inspection stage, discovery collection, and learning journal.
- Tap **Leaderboard** in the bottom navigation to open **Outpost Records** for local performance summaries, mode/period filters, and ranking rules (online global rankings await shared backend integration).

- Tap **Progress** for completion, games played, best score, stars, and the most recent result. Open **Game History** from there or from the profile entry.
- Tap the portrait to open **Profile**. The five destinations remain available on Home and Games. The depot campaign has its own Back button.

The project includes mock data, touch feedback, animated XP and progression meters, animated water glints, and original local artwork.

## Project structure

| Folder | Purpose |
| --- | --- |
| `lib/home/` | Lobby composition, HUD, continue prompt, and illustrated map |
| `lib/games/` | Mode selection and illustrated station previews |
| `lib/waste_catcher/` | Sorting Depot 4-stage campaign, level briefing, drag-and-drop gameplay engine, and interactive tutorial |
| `lib/maze/` | Living Maze campaign, validated layouts, touch engine, training, results, and review |
| `lib/quiz/` | Field Laboratory Eco Quiz campaign, 120+ question bank, 6 challenge types, tutorial, and review |
| `lib/guide/` | Eco Archive waste encyclopedia, classification library, specimen inspection, discovery tracking, and learning journal |
| `lib/leaderboard/` | Outpost Records leaderboard, ranking policy, period calculator, session adapter, and personal performance |
| `lib/ui/` | Pressable controls, progress meters, surface styling, and custom glyphs |
| `lib/theme/` | Palette, type, asset identifiers, and app theme |
| `lib/navigation/` | Five-destination navigation and preview panels |
| `lib/models/` | Player, station, level, activity, and recommendation models |
| `lib/data/` | Lobby repository contract and two mock player profiles |
| `assets/` | Original WebP artwork and locally bundled fonts |
| `test/` | Lobby behavior, compact layouts, and progression checks |

A future backend adapter can implement `SortingProgressRepository` (`LobbyRepository.loadLobby()` + `recordSortingResult(SortingResult)`) and `WasteItemRepository` to supply backend-managed levels, stages, waste catalogs, and official progression. This build runs offline with `MockLobbyRepository`, `LocalWasteItemRepository`, and `LocalSortingProgress` (Android `SharedPreferences` via the `ecosort/local` channel). See [HANDOVER.md](HANDOVER.md) for current provisional rules and future API data requirements.

## Verify and build

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The debug build writes `build/app/outputs/flutter-apk/app-debug.apk`. For public distribution, configure the team's signing key in the ignored `android/key.properties` file. Then run `../flutter_application_1/tool/package_android_download.ps1` from this directory to build the release APK and print its version and SHA-256. Back up the keystore and credentials privately so future APKs can use the same signing key.

See [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) for typography, color, interaction conventions, and artwork prompts. The Android screenshots and tutorial practice recording are in the local EcoSort delivery folder.

## Answer Review

Tap **Review (N)** on either Waste Catcher result to open Mission Debrief. **Sorting Log** lists the actual finalized outcomes in recording order. Use **All**, **Correct**, **Incorrect**, and **Missed** to narrow the log, then tap an item to see the selected and expected bins, disposal guidance, and recognition tips. **Coach Notes** explains this attempt’s category performance and highlights what to practice on the next shift.

Back closes an inspection before returning to the original result. The review also offers a fresh retry and a return to the campaign. A saved clear can offer its next eligible level. Reviewing is read-only.

## Living Maze

Open **Living Maze** from the Home map or **Maze Waste Sorting** in Games. The campaign has four stages and 20 trails. Open **How to Play** for five hands-on exercises and an introduction to all five material bays. Choose **Play Level** for an available trail or **Replay Level** for a cleared one.

Hold the specimen marker and trace the limestone corridor. Lift and grab again to continue from your last position. Drive the specimen onto the center of the material bay to register its delivery. A hedge blocks the item, and the HUD shows the current objective, clock, lives, and accuracy.

Local progress shares the existing profile store with Waste Catcher. First clears grant XP, replay can improve stars and score, and the campaign unlocks the next prerequisite level. **Trail Review** uses the actual delivered and unfinished items from the attempt. The initial combined totals are 60 levels and 180 possible stars across Waste Catcher, Living Maze, and Eco Quiz, derived from the published definitions.

## Player Record & Outpost Systems

- **Eco Archive (`Guide` tab):** Interactive 40-specimen waste encyclopedia, classification library, pinch-to-zoom inspection stage, bookmarks, and learning journal (`lib/guide/`).
- **Outpost Records (`Leaderboard` tab):** Local-first competitive ranking architecture, Asia/Manila (`UTC+08:00`) period boundaries, and personal ranking summaries (`lib/leaderboard/`, `docs/LEADERBOARD_INTEGRATION.md`).
- **Player Record (`Profile` tab):** Tideglass Outpost HQ, customizable explorer name and 5 HD portraits synced with the Home HUD, Career Progression, Performance Analytics, Station Mastery, searchable Game History with read-only Mission Reports, Personal Records, and Learning Insights (`lib/profile/`, `docs/PROFILE_INTEGRATION.md`).
- **Hall of Honors (Home HUD & Player HQ):** 38 data-driven achievements across 8 categories, 6 major trophies, cosmetic title/seal/trophy rewards with idempotent claiming, featured honor showcase, and historical reconciliation (`lib/achievements/`, `docs/ACHIEVEMENT_INTEGRATION.md`).
- **Outpost Control Center (Home HUD & Player HQ):** Centralized, reactive, and persistent settings system covering Audio & Haptics (master/music/SFX volume scaling), Graphics & Display presets (`Battery Saver`, `Balanced`, `High Quality`, `Custom`), Gameplay Preferences, Accessibility (text scaling, high contrast, reduced motion, enhanced waste identification), Notifications, Data & Storage, Help & Support with FAQ, and About EcoSort (`lib/settings/`, `docs/SETTINGS_INTEGRATION.md`).

The level rules, persistence contract, and current verification are in [HANDOVER.md](HANDOVER.md).

## Phase 17A mobile entry

Run the standard build on the active Pixel 6 Android emulator.

```powershell
flutter run -d emulator-5554
```

Existing explorers resume their original profile. On a new local profile, use **Continue as Guest**, set a display name and avatar, and start the six-chapter field orientation. **Profile → Account Management** can edit the local identity, replay onboarding, view privacy information, or end the guest session. **Help & Support** also offers replay.

Local guest play works offline. Remote login, registration, email recovery, account linking, and cloud sync are deferred. The available entry paths are Guest Mode and the email forms. Phase 17A uses the turtle portrait for the Android launcher and system launch badge. See [authentication integration](AUTHENTICATION_INTEGRATION.md), [session migration](SESSION_MIGRATION.md), [onboarding](ONBOARDING_INTEGRATION.md), and the [branding guide](ECOSORT_BRANDING_GUIDE.md).

See the [Phase 17A verification report](docs/PHASE17A_VERIFICATION.md) for the cold-start recording, actual emulator screens, and data preservation results.
