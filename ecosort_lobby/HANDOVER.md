# EcoSort — Tideglass Outpost · Development Handover

**Workspace:** `C:\mobile\ecosort_lobby`  
**Phase:** Phase 17B — Cinematic opening motion  
**Updated:** 2026-11-28

---

## 1. Project Status Before Phase 10

- **Analyzer & Compilation:** `flutter analyze` passes with **0 issues** (`No issues found!`).
- **Automated Tests:** `flutter test` passes **37/37 tests** across `test/answer_review_test.dart`, `test/campaign_test.dart`, `test/lobby_test.dart`, `test/tutorial_test.dart`, `test/sorting_engine_test.dart`, `test/pause_system_test.dart`, `test/level_completed_test.dart`, and `test/game_over_test.dart` (0 failed, 0 skipped).
- **Android Build & Runtime:** Updated debug APK (`build\app\outputs\flutter-apk\app-debug.apk`) built, installed, and launched on `emulator-5554` (Android 15 API 35, `1080x2400`) with 0 `org.ecosort.ecosort` error-level `logcat` entries. Phase 07 (`LevelCompletedOverlay`) & Phase 08 (`GameOverOverlay`) verified via automated widget/engine/persistence tests (`34/34` passing) plus clean Android APK launch.
- **Navigation Integration:** Connected `WasteCatcherLevelScreen` and `CatcherTutorialScreen` ("Start Playing" / "Skip Tutorial") in `LobbyNavigation` directly to `SortingGameScreen` with `LocalSortingProgress` persistence via `LobbyScreen` -> `LobbyNavigation`. Maze Waste Sorting and Eco Quiz continue to use `_showPlayPreview` as out-of-scope future modes.
- **Tutorial Refactoring:** Completed `PracticeController`, `TrainingBay`, `CatcherTutorialScreen`, and `SortingArena` migration to `SortingBoard` and `SortOutcome` (touch, hold, drag, release into four stationary bins).

---

## 2. Recovery Findings & Errors Resolved

### Inherited from Codex
- 20-level, 4-stage Waste Catcher catalog (`lib/data/mock_waste_catcher_levels.dart`) with `CampaignStage` (`depot`, `coastal`, `industrial`, `mastery`) and stage artwork (`assets/art/campaign/*.webp`).
- 40-item waste catalog (`lib/data/mock_waste_catalog.dart`) with local sprites (`assets/art/waste/*.webp` + `assets/art/tutorial/*.webp`).
- Reusable gameplay engine (`lib/waste_catcher/gameplay/`): `SortingBoard`, `SortingSession`, `SortingArena`, `SortingHud`, `SortingOverlays` (`ShiftCountdown`, `ShiftPause`, `ShiftResultPanel`), `SortingGameScreen`, `SortingAudio`.
- Android persistence & audio bridge (`android/app/src/main/kotlin/org/ecosort/ecosort/MainActivity.kt` + `lib/data/local_sorting_progress.dart`, `assets/audio/*.wav`).
- Multi-stage campaign UI (`StageSelector`, `DepotRoute`, `LevelBriefing`, `WasteCatcherLevelScreen`).

### Inherited from Claude (Interrupted Mid-Refactor)
- Migrated `PracticeController`, `TrainingBay`, and `CatcherTutorialScreen` toward `SortingBoard` and `SortOutcome`.
- Left 22 errors, 7 warnings, and 2 info diagnostics across:
  - `lib/navigation/lobby_navigation.dart`: `onPlay`/`onHowToPlay` signature mismatches and still routing Waste Catcher to `_showPlayPreview` instead of `SortingGameScreen`.
  - `lib/waste_catcher/tutorial/practice_controller.dart`: missing `dart:ui` import for `Offset`, unused `_random` field, and missing `_passed` transition for `TutorialStage.controls`.
  - `lib/waste_catcher/tutorial/training_bay.dart`: duplicate `TrainingCompleteMedal` conflicting with `tutorial_lessons.dart`, plus unused imports.
  - `lib/waste_catcher/tutorial/tutorial_screen.dart`: ambiguous `TrainingCompleteMedal` import and unused `isCorrect` extension.
  - `lib/waste_catcher/stage_selector.dart`: unused `level_definition.dart` import and `__` wildcard.
  - `lib/data/waste_item_repository.dart`: null-aware element lint.
  - `test/campaign_test.dart`, `test/lobby_test.dart`, `test/tutorial_test.dart`: outdated 5-level/15-total assertions, old `onPlay`/`onHowToPlay` signatures, and obsolete `BinRack`/`TrainingGeometry` test calls.

### Recovery Changes Implemented
1. Resolved all analyzer errors/warnings/info in `lib/` (`waste_item_repository.dart`, `stage_selector.dart`, `practice_controller.dart`, `training_bay.dart`, `tutorial_screen.dart`, `lobby_navigation.dart`, `lobby_screen.dart`).
2. Fixed `PracticeController`:
   - Added `dart:ui` import; removed unused `_random`.
   - Fixed `TutorialStage.controls` so correct drag-and-drop advances the stage, and allowed correct sorts on `incorrect`/`missed` stages to advance as well.
   - Cycled items in overview stages (`welcome`, `hud`) so the demo bay remains animated for `Pause demo` / `Resume demo`.
3. Fixed `SortingArena`:
   - Removed overlapping `'TRAINING'` badge when `training == true` (so `TrainingBay`'s mode badge renders cleanly).
   - Added animated `_DragGuideHint` curve indicator on Stage 2 (`controls`) when `guide == true`.
4. Adjusted `SortingGeometry.opening` height from `.13` to `.165` (`y: .805..0.97`) so the interactive drop target covers the full visible bin opening and body.
5. Wired `LobbyScreen` -> `LobbyNavigation` -> `SortingGameScreen` + `SortingProgressRepository` (`_saveSortingResult`).

---

## 3. Phase 05 Implementation Audit

| Requirement | Status | Notes |
| --- | --- | --- |
| Falling item engine (`SortingBoard` / `SortingSession`) | Test-verified & Runtime-verified | Delta-time movement, lane spacing, seeded deck |
| Touch-and-hold + drag-and-drop interaction | Test-verified | Only held item pauses; timer & other items continue |
| Four stationary bins & drop target validation | Test-verified & Runtime-verified | Biodegradable, Recyclable, Residual, Special Waste |
| Correct / incorrect / missed / invalid release | Test-verified | Single-processing, no upward-drag exploit, safe cancel |
| Scoring, combo, accuracy, lives, timer | Test-verified & Runtime-verified | +100 / -25 / -15, 3x=1.2, 5x=1.5, 10x=2.0, min 0 |
| Session states & countdown / pause / result | Test-verified & Runtime-verified | Initializing..Abandoned, lifecycle auto-pause, temporary overlays |
| 20-level campaign & 4 stages | Test-verified & Runtime-verified | 5 levels/stage, stage tabs, dynamic totals (30 total) |
| Level & stage unlocking | Test-verified | Prerequisite chain; demo L1–L2 cleared, L3 next |
| 9-stage tutorial & interactive practice | Test-verified | Reuses `SortingBoard`, no official XP/stars awarded |
| Local persistence & duplicate-reward guard | Test-verified | Android `SharedPreferences` via `ecosort/local` channel |
| Navigation integration | Test-verified & Runtime-verified | Home, Games, Campaign, Tutorial -> `SortingGameScreen` |
| Multimedia assets (40 sprites, stage art, audio) | Implemented & Runtime-verified | All 40 waste sprites, 4 stage maps, 5 arena arts, 12 WAVs |
| Audio & haptics | Implemented (native bridge) | `SoundPool` + `MediaPlayer` + `HapticFeedback` |
| Future backend integration readiness | Implemented (source-reviewed) | `LobbyRepository`, `SortingProgressRepository`, `WasteItemRepository`, immutable `SortingResult` |
| Automated tests (`flutter test`) | Test-verified (25/25 passing) | `lobby_test`, `campaign_test`, `tutorial_test`, `sorting_engine_test` |

---

## 4. Gameplay, Scoring, and Progression Rules (Provisional)

- **Mechanics:** Items fall from `y = 0.105` toward `y = 0.97` in normalized arena coordinates. Touching and holding an item freezes only that item; dragging >= `0.012` transitions it to `dragging`; releasing inside a bin (`y: 0.805..0.97`) triggers `correct` or `incorrect`. Releasing outside resumes falling from `max(grabY, currentY)`.
- **Scoring:** `+100` base correct (multiplied by `1.2x` at 3+ combo, `1.5x` at 5+, `2.0x` at 10+ on Levels 2–20; no combo on Level 1), `-25` incorrect, `-15` missed, floored at `0`.
- **Lives:** `5` (Levels 1–10), `4` (Levels 11–15), `3` (Levels 16–20). Level 1 has `missedLifeCost: 0`.
- **Stars (1–3):** Completion grants 1+ stars; 2 stars at `targetScore` + `clamp(accuracy+5, 80..95)%`; 3 stars at `round(targetScore*1.08)` + `clamp(accuracy+8, 92..98)%` + `2+` lives. Highest star count preserved on replay; XP awarded once per level.
- **Totals (Demo Player):** Catcher `2/20` (10%, `6/60` stars), Maze `1/5`, Quiz `2/5`, Overall `5/30` (`17%`), Total Stars `14/90`.

---

## 5. Verification Checkpoints & Next Phase Recommendation

- **Checkpoint A–C (Source & Tests):** Resolved all 31 analyzer diagnostics from the interrupted handoff (`flutter analyze`: `No issues found!`) and updated/expanded test suites (`flutter test`: `25/25` passed, `0` failed, `0` skipped).
- **Checkpoint D (Android Build & Runtime):** Freed disk space (~14 GB) by clearing stale `build/` and temp caches, built `build\app\outputs\flutter-apk\app-debug.apk`, installed on `emulator-5554`, and verified Lobby, Waste Catcher Campaign, and `SortingGameScreen` launch with 0 error-level `logcat` entries.
- **Remaining Limitations / Out-of-Scope:**
  - Maze Waste Sorting and Eco Quiz remain placeholder previews (`_showPlayPreview`) per Phase 05 scope.
  - Production backend/auth sync is not implemented (`LocalSortingProgress` uses local `SharedPreferences` + demo profile baseline).
  - No `.git` repository exists in `C:\mobile\ecosort_lobby`; consider initializing Git for future checkpoints.
- **Next Phase Recommendation:** Proceed to **Phase 06** (Maze Waste Sorting / Eco Quiz expansion or backend integration) on top of this verified Phase 05 baseline.

---

## 6. Phase 06 Checkpoints

### Checkpoint A — Project Inspection (Completed)
- Inspected `lib/waste_catcher/gameplay/` (`sorting_arena.dart`, `sorting_board.dart`, `sorting_session.dart`, `sorting_game_screen.dart`, `sorting_overlays.dart`, `sorting_audio.dart`), `lib/ui/waste_bin_badge.dart`, `lib/waste_catcher/tutorial/tutorial_lessons.dart`, `lib/waste_catcher/level_briefing.dart`, `android/app/src/main/kotlin/org/ecosort/ecosort/MainActivity.kt`, and `pubspec.yaml`.
- Confirmed current bins use `assets/art/arena/{green,blue,amber,red}.webp` rendered in `SortingArena._Bin` with `SortingGeometry.opening` (`y: 0.805..0.97`, width `0.226`, x-offset `bin.index * 0.25 + 0.012`).
- Confirmed `SortingAudio` + `MainActivity.kt` already support `sound` (SFX via `SoundPool`), `music` (`harbor.wav` via `MediaPlayer`), and `haptics` (`HapticFeedback.selectionClick()`), persisted via `SharedPreferences` (`ecosort-local`). `masterSound` and `reducedMotion` can be added cleanly on top.
- Baseline verified: `flutter analyze` (0 issues), `flutter test` (25/25 passing).

### Checkpoint B — Waste Bin Visual Redesign (Completed)
- Generated 4 cohesive stylized 3D realistic waste segregation bin assets (`assets/art/arena/bin_green.png`, `bin_blue.png`, `bin_amber.png`, `bin_red.png`) — matte HDPE plastic with brushed steel rims, clear open top disposal mouths, and front category emblems (no robotic/sci-fi motifs).
- Updated `binArtworkAssets` in `lib/ui/waste_bin_badge.dart` so `WasteBinMark` / `WasteBinBadge` (used in `BinPalette`, `BinGuideLesson`, and `LevelBriefing`) share the exact same realistic bin artwork as `SortingArena`.
- Updated `SortingArena._Bin` (`lib/waste_catcher/gameplay/sorting_arena.dart`) to render with `BoxFit.contain` (`Alignment.bottomCenter`), removed the redundant top-opening `WasteBinMark` overlay so the disposal opening stays unobstructed, and added responsive hover scale (`1.04x`), correct-sort pop, and incorrect-sort subtle shake (all respecting `reducedMotion` / `MediaQuery.disableAnimationsOf`).

### Checkpoint C & D — Game Paused Screen & Secondary Features (Completed)
- Added `lib/waste_catcher/gameplay/pause_views.dart` with Tideglass Outpost-themed `PauseMainMenu`, `PauseConfirmationView`, `PauseHowToPlayView`, and `PauseSettingsView`.
- Updated `ShiftPause` & `ShiftCountdown` in `lib/waste_catcher/gameplay/sorting_overlays.dart` to show live mission metadata, live session snapshot (score/target, time, lives, accuracy, sorted, wrong, missed, combo), prominent `Resume Game` with `3 → 2 → 1 → GO` resume countdown, and `reducedMotion`-aware entrance transitions.
- Updated `SortingSession.resume({Duration countdown})` in `lib/waste_catcher/gameplay/sorting_session.dart` to support resume countdown without resetting `_started` or double-spawning items, and guarding against duplicate resume calls.
- Extended `SortingAudio` (`lib/waste_catcher/gameplay/sorting_audio.dart`) and `MainActivity.kt` to support and persist 5 preferences: `Master Sound`, `Sound Effects`, `Background Music`, `Haptic Feedback`, and `Reduced Motion`.
- Updated `SortingGameScreen` (`lib/waste_catcher/gameplay/sorting_game_screen.dart`) for nested pause view navigation, Android system back button handling, and lifecycle background auto-pause without auto-resume.

### Checkpoint E — Testing, Android Runtime Verification, & Documentation (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> `No issues found!`.
- **Automated Tests:** Added `test/pause_system_test.dart` and expanded `test/sorting_engine_test.dart`; updated `test/campaign_test.dart` and `test/tutorial_test.dart` for `Exit Level` confirmation. Full suite: `flutter test` -> **28/28 passed** (0 failed, 0 skipped).
- **Android Runtime:** Built `build\app\outputs\flutter-apk\app-debug.apk`, installed on `emulator-5554`, and verified `SortingGameScreen` with the 4 realistic waste bins (`phase06_gameplay.png`) and `ShiftPause` over frozen gameplay (`phase06_paused.png`) with 0 app error logs.
- **Next Recommended Phase:** **Phase 07 — Level Completed Screen and Reward Presentation** (in progress below).

---

## 7. Phase 07 Checkpoints

### Checkpoint A & B — Inspection & Completion/Reward Logic (Completed)
- Verified `SortingSession._finish` (`lib/waste_catcher/gameplay/sorting_session.dart`): single-result guard (`if (result != null) return`), `board.clear()`, terminal `state` freezing `canTick`, accuracy bonus + `starThresholds` calculation (`1..3` stars), and immutable `SortingResult` with item-level `SortingEvent` history.
- Verified `LocalSortingProgress.record` (`lib/data/local_sorting_progress.dart`): serialized `_pending` queue, `sessionId` idempotency, and `alreadyCleared` replay XP guard (`0` XP on replay).
- Extended `SavedSortingRun` (`lib/waste_catcher/gameplay/sorting_overlays.dart`) and `LobbyNavigation._saveSortingResult` (`lib/navigation/lobby_navigation.dart`) with pre/post `PlayerSummary` (`leveledUp`), `previousBestScore`, `previousStars`, dynamically resolved `unlockedLevels`, `stageCompleted`, `campaignCompleted`, and `nextLevel` (using prerequisite rules rather than hardcoded `number + 1`).

### Checkpoint C, D & E — Cinematic Level Completed Screen & Progression Polish (Completed)
- Created `lib/waste_catcher/gameplay/level_completed_screen.dart` (`LevelCompletedOverlay`):
  - Celebratory star arch (`1..3` animated golden stars with sound/haptic reveal cues and celebratory particles, skippable on tap and disabled under `reducedMotion`).
  - Dynamic Victory Header (`Mission Complete` / `Stage Complete` / `Tideglass Guardian`), actual stage/level title, animated score count-up against `targetScore`, and `NEW BEST!` indicator (only when strictly exceeding `previousBestScore`).
  - Performance breakdown (`ACCURACY`, `BEST COMBO`, `LIVES`, `TIME`, `Sorted`, `Wrong`, `Missed`), data-backed educational note, and 4-category summary using the redesigned `WasteBinMark` icons.
  - XP progression bar + `LEVEL UP! LV X -> LV Y` banner (only on actual level-up; `+0 XP` shown on replay).
  - Dynamic milestone banners for `NEW LEVEL UNLOCKED`, `STAGE COMPLETE`, and `ALL CAMPAIGN LEVELS CLEARED` (with no broken `Next Level` button on final campaign completion).
  - Working actions: `Next Level` (double-tap guarded), `Replay Level`, `Review (N)` (opens `_AnswerReviewBody` showing item-level `SortingEvent` outcomes + explanations), and `Return to Campaign`.
- Connected `ShiftResultPanel` (`sorting_overlays.dart`) and `SortingGameScreen` (`sorting_game_screen.dart`) to `LevelCompletedOverlay`, popping the newly unlocked level selection ID back to `WasteCatcherLevelScreen` on return.

### Checkpoint F — Testing, Android Build/Launch, & Documentation (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> `No issues found!`.
- **Automated Tests:** Added `test/level_completed_test.dart` covering failed-run exclusion, 1–3 star displays, `NEW BEST!`, `LEVEL UP!`, duplicate-XP protection, stage completion, final campaign completion (`Tideglass Guardian`, no `Next Level` button), `_AnswerReviewBody`, double-tap guard, compact layout (`320x568`), and Home/Games/Campaign synchronization. Full suite: `flutter test` -> **31/31 passed** (0 failed, 0 skipped).
- **Android Build & Launch:** Built `build\app\outputs\flutter-apk\app-debug.apk`, installed and launched on `emulator-5554` with 0 app error logs.
- **Next Recommended Phase:** **Phase 08 — Game Over Screen, Failure Analysis, and Retry Experience** (in progress below).

---

## 8. Phase 08 Checkpoints

### Checkpoint A & B — Inspection & Failure Logic (Completed)
- Added `FailureReason` enum (`noLivesRemaining`, `timeExpired`, `targetScoreNotReached`, `accuracyNotMet`, `insufficientProcessed`) to `lib/models/sorting_result.dart` and attached it to `SortingResult.failureReason`.
- Updated `SortingSession._finish` (`lib/waste_catcher/gameplay/sorting_session.dart`) to record the authoritative `FailureReason` on `SessionState.failed`, while keeping `xp = 0`, `stars = 0`, `board.clear()`, and immutable `SortingResult`.
- Updated `LocalSortingProgress.record` (`lib/data/local_sorting_progress.dart`) to persist `failureReason` in `SortingReceipt.result` for failed attempts without awarding XP or unlocking levels.

### Checkpoint C & D — Immersive Game Over Screen, Analysis, & Retry (Completed)
- Created `assets/art/arena/shift_ended.jpg` (960x540 stylized 3D Sorting Depot standby illustration at dusk, precached in `SortingGameScreen._prepare`).
- Created `lib/waste_catcher/gameplay/game_over_screen.dart` (`GameOverOverlay`):
  - Atmospheric standby header with live mode/stage/level info and authoritative `FailureReason` headline (`No Lives Remaining`, `Target Score Not Reached`, `Accuracy Requirement Not Met`, `More Items Needed`, or `Time Expired`).
  - Objective progress card (score vs target bar + percentage + short points, accuracy chip, minimum items chip).
  - Performance summary (`ACCURACY`, `BEST COMBO`, `LIVES LEFT`, `TIME USED`, `Sorted`, `Wrong`, `Missed`) and historical best/stars preservation note.
  - Deterministic failure analysis & improvement tips + weak-category badges using `WasteBinMark`.
  - Functional double-tap-guarded `Try Again`, `Review (N)` (`_MistakeReviewBody` prioritizing wrong/missed items), and `Level Selection`.
- Wired `ShiftResultPanel` (`lib/waste_catcher/gameplay/sorting_overlays.dart`) to route failed results to `GameOverOverlay`.

### Checkpoint E — Testing, Android Build/Launch, & Documentation (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> `No issues found!`.
- **Automated Tests:** Added `test/game_over_test.dart` covering authoritative `FailureReason` detection (`noLivesRemaining`, `targetScoreNotReached`), immutable failed-session state, `0` XP / `0` stars / preserved 3-star records, `failureReason` persistence, duplicate receipt guard, objective progress, recommendations, `_MistakeReviewBody`, compact `320x568` layout, and double-tap-guarded `Try Again`. Full suite: `flutter test` -> **34/34 passed** (0 failed, 0 skipped).
- **Android Build & Launch:** Building `build\app\outputs\flutter-apk\app-debug.apk` and verifying launch on `emulator-5554`.
- **Next Recommended Phase:** **Phase 09 — Interactive Answer Review, Waste Classification Explanations, and Personalized Learning Feedback** (in progress below).

---

## 9. Phase 09 Checkpoints

### Checkpoint A & B — Inspection, Educational Catalog, & Category Analysis (Completed)
- Verified `SortingEvent` (`lib/models/sorting_result.dart`) records immutable item-level outcomes (`runtimeId`, `itemId`, `itemName`, `correctBin`, `selectedBin`, `outcome`, `scoreChange`, `explanation`, `elapsed`), excluding temporary invalid releases and unresolved items.
- Extended `WasteItemDefinition` (`lib/models/waste_item.dart`) with optional reusable educational fields (`recognitionTip`, `disposalMethod`, `environmentalImpact`, `handlingPrecaution`) for Answer Review and future Waste Guide / backend API integration.
- Created `lib/waste_catcher/gameplay/review_analysis.dart` (`ReviewAnalysis`, `CategoryPerformance`, `ReviewFilter`, `ConfusedClassificationPair`, `ReviewRecommendation`) with deterministic category accuracy, confusion-pair detection, and fallback educational guidance.

### Checkpoint C, D, & E — Answer Review Screen, Navigation, & Verification (Completed)
- Created `lib/waste_catcher/gameplay/answer_review_screen.dart` (`AnswerReviewScreen`):
  - Mission Debrief header with live mode, stage, level, score, accuracy, and cleared/incomplete status.
  - Segmented `Correct / Incorrect / Missed` distribution card, 4-category performance card (`WasteBinMark`, `Not encountered` state, `Strongest` / `Practice` badges), and personalized learning tips.
  - Functional `All / Correct / Incorrect / Missed` filters with live counts and meaningful empty states.
  - Interactive outcome cards displaying actual `WasteItemDefinition` sprites, non-color-only status badges, `Your bin` (omitted on `Missed`) vs `Correct` bin, and tap-to-inspect `_ItemInspectionView` with `Previous`/`Next` navigation and Android Back preserving filter state.
  - Footer actions: `Back to Results`, `Retry Level`, `Return to Campaign`, and `Next Level` (only when `result.completed && saved?.nextLevel != null`).
- Connected `LevelCompletedOverlay`, `GameOverOverlay`, `ShiftResultPanel`, and `SortingGameScreen._openReview` via dedicated `/waste-catcher/review` route so returning from review never re-triggers rewards or persistence.
- Enriched `mock_waste_catalog.dart` with item-specific `recognitionTip` and `handlingPrecaution` metadata.
- **Next Recommended Phase:** **Phase 10 — Maze Waste Sorting: Campaign Architecture and Level Selection Experience** (do not start automatically).

### Checkpoint A follow-up - Workspace baseline

- Source inspection found both result actions and the earlier interactive review in place. The main usability gaps were the compact view's repeated panels, filters below the analysis, eager item rendering, loss of scroll position after inspection, and unguarded duplicate review pushes.
- Baseline Flutter commands were requested. The sandboxed Flutter launcher stalled on its SDK cache lock and ADB failed to create its home directory. Drive C had 21.4 GB free before any Android build.

### Checkpoint B follow-up - Review data and education

- Review still reads the immutable, ordered `SortingResult.events`. Comparison copy now states the actual count of mis-sorts, ties fall back to the official category order, and missed-item coaching names an actual specimen from the attempt.
- Updated catalog explanations and removed ambiguous damaged-battery instructions using [EPA household battery guidance](https://www.epa.gov/recycle/used-household-batteries). The depot classifications retain their existing game answers.
- Baseline verification outside the sandbox passed Flutter analysis and all 37 tests. Flutter initially detected no running Android device. Three Android virtual devices were installed.

### Checkpoint C follow-up - Inspection lab interface

- Added the original 1100 x 619 inspection lab illustration and an illustrated Mission Debrief header, compact performance readouts, Sorting Log and Coach Notes, and an item display dial.
- Outcome rows are built lazily. Inspection uses a dedicated detail route and keeps the underlying scroll position and active filter. Educational cards use readable type, and statuses pair labels with icons.
- The outcome snapshot now stores an optional artwork path. Older results can still resolve art from the catalog.

### Checkpoint D follow-up - Navigation and progression

- Both terminal game overlays pass the original immutable result to one guarded review route. Item details are a nested route. System Back and the toolbar restore the original result, while retry, campaign, and eligible Next Level use the original gameplay handlers. A completed attempt stays frozen under the review, and review has no persistence callback.
- Coach Notes ranks the current attempt only. Category accuracy is correct divided by encountered, including misses in the denominator. Strongest requires at least two encounters and one correct sort. Practice prioritizes the most incorrect or missed items, then lower accuracy. Official category order breaks remaining ties. Unseen categories show “Not encountered.” The lead confusion states its exact frequency and missed-item guidance names an item that was missed.
- Updated recognition cues across the bundled catalog. Handling-specific disposal guidance covers batteries, damaged power banks, fluorescent lamps, and chemical containers. The depot’s accepted streams are fictional. Clean plastics, glass, food scraps, and soiled paper can have different acceptance rules by location and condition.
- The optional mistake practice was deferred to keep the review focused and avoid a second scoring or practice path in the result flow.
- Future Waste Guide should consume `WasteItemRepository` using the existing stable item ID, display name, category, asset, explanation, recognition tip, disposal method, environmental impact, and handling precaution. The backend should use the existing level, stage, and attempt IDs, preserve ordered outcome records with unique runtime IDs within an attempt, nullable selected bin, score delta, elapsed milliseconds, and optional artwork reference. Use the attempt ID to make result submission idempotent.

### Checkpoint E follow-up - Automated verification

- `flutter analyze` reported no issues. `flutter test` passed 39 tests. The two game-to-review integration tests cover victory and failure from live SortingSession events, invalid release, repeated item IDs, artwork snapshot, immutable history, preserved receipts and rewards, Android-style Back, retry, and eligible Next Level. Review widget tests cover all four filters, zero outcomes, inspection, scroll preservation, and a 320 × 568 logical viewport at 125% text scale.
- `flutter devices` detected Android 15 / API 35 on the Pixel 6 AVD at `emulator-5554`. The normal app was built and launched and a live campaign Level 3 miss-only attempt opened its five-record review.
- Source changes for this pass are in `lib/models/sorting_result.dart`, `lib/data/local_sorting_progress.dart`, `lib/data/mock_waste_catalog.dart`, `lib/waste_catcher/gameplay/sorting_session.dart`, `lib/waste_catcher/gameplay/sorting_game_screen.dart`, `lib/waste_catcher/gameplay/review_analysis.dart`, `lib/waste_catcher/gameplay/answer_review_screen.dart`, `lib/waste_catcher/gameplay/game_over_screen.dart`, `lib/waste_catcher/gameplay/level_completed_screen.dart`, and `test/answer_review_test.dart`. Documentation is in `README.md`, `DESIGN_SYSTEM.md`, and this handover. New game art is `assets/art/arena/inspection_lab.jpg`.

### Checkpoint E follow-up - Android runtime and screenshots

- Pixel 6 AVD, Android 15, API 35. The ordinary app launched from the debug APK. Its real Level 3 campaign attempt reached Game Over with five misses, and Review opened those five records.
- Controlled Android runs drove the real SortingSession and result widgets using temporary in-memory progression. The failed fixture recorded one correct, one incorrect, and one missed sorting outcome. Verified filter navigation, selected and correct bins in Item Inspection, absent selected bin on a miss, item-specific copy and Coach Notes, Android Back, and retry into the same Level 3. The save callback fired once.
- The successful fixture recorded four correct and one incorrect. Verified Review (5), review retention across Home and foreground, Android Back to Mission Complete, and the eligible Next Level into Level 2. The save callback fired once. The completed fixture replayed an already cleared level and earned zero additional XP. Automated tests separately compare stars, XP, unlocks, and the stored receipt before and after review.
- Actual Android fixture captures are [Mission Debrief](docs/screenshots/phase09-mission-debrief.png), [Item Inspection](docs/screenshots/phase09-item-inspection.png), and [Coach Notes](docs/screenshots/phase09-coach-notes.png). The debug banner identifies the temporary fixture build.
- Both result overlays expose Review (0) for the empty-state path. The review test opens it from the failure overlay and returns through Back.
- Physical device audio output and vibration were outside the headless emulator verification. Native sound and haptic preferences remain connected through the existing SortingAudio bridge. The reduced-motion preference is exercised in Flutter tests.
- Next development phase is **Phase 10 — Maze Waste Sorting: Campaign Architecture and Level Selection Experience**.

- Final normal debug APK after the Review (0) change was rebuilt and installed on the Pixel 6 AVD. Analyzer and all 39 tests passed again.
- Compact layout is automated-test verified at 320 × 568 and 125% text. The final Android app also stayed on the current Level 3 review at a 320 × 568 logical viewport. All four filter controls and Retry remained reachable, and no Flutter RenderFlex overflow appeared in logcat. The emulator display size was restored after the check.

- In the final normal build, Review opened the five recorded misses from a live Level 3 run. Return to Campaign restored Depot Training with Level 3 available and selected.

## 10. Phase 10 — Living Maze

### Checkpoint 10A — Campaign and data

- The pre-Phase 10 Maze was a five-level preview. Its demo baseline was one clear, two stars, and score 680. Existing Catcher receipts were already stored in a version-1 SharedPreferences envelope.
- Added four stages and 20 stable `maze-l1` through `maze-l20` definitions. Home and Games route to the campaign, whose stage selector, access checks, trail nodes, objectives, and Play / Replay actions use the current lobby snapshot.
- The shared catalog maps 20 eligible items to five independent Maze material IDs. Residual, hazardous, electronic, and ambiguous items stay outside the Maze pool. Existing Catcher categories are retained.
- Baseline analyzer was clean. The previous handover recorded 39 passing tests. The current suite updates expectations for 45 levels and 135 possible stars.
- Next checkpoint was engine geometry and exact input mapping.

### Checkpoint 10B — Engine and geometry

- Implemented deterministic seeded growing-tree maps, shortcut passages, separate terminal delivery bays, and BFS that excludes other destinations on the route to the selected bay.
- Wall movement clips the full segment against radius-expanded walls. Stepwise movement tests delivery zones and permits axis sliding. Pointer ownership and cancellation are handled by the session.
- Five targeted engine tests passed, including mechanical completion of all 20 seeds, invalid layouts, a high-speed wall crossing attempt, timer and pause, outcome records, and lives exhaustion.
- Next checkpoint was the illustrated board and its real touch integration.

### Checkpoint 10C — Visual environment and gameplay

- Added an original coastal panorama, four stage panoramas, five realistic material bins, and a foliage texture from generated artwork. The board uses procedural limestone shading and paints foliage from the same wall grid used by collision. Assets are bundled locally under `assets/art/maze/`.
- Added the live HUD, one-item deck, score and combo, wall and bin feedback, and native audio/haptics. Garden ambience is an original synthesized WAV using the existing Android audio channel.
- Targeted gameplay engine tests passed. Route and Android checks continue under 10F.
- Next checkpoint was hands-on training.

### Checkpoint 10D — Interactive training

- Added nine lessons covering all five bays, hold-and-move, hedge contact, correct delivery, a deliberate wrong delivery, and a two-item practice challenge. Training gates use the live Maze session and touch surface, with reset, back, skip, and launch.
- Tutorial completion has a persistent version-1 envelope flag. Practice sessions have zero campaign XP or stars and do not create campaign receipts.
- Next checkpoint was result presentation, review, and persistence.

### Checkpoint 10E — Results and progression

- Maze results freeze the actual item, material, selected bay, outcome, score delta, and time. Wrong deliveries count toward accuracy while unfinished-at-timeout items have a separate review filter and null selected bay. Coach feedback uses an actual confusion or unfinished item.
- Added Maze victory, failure, pause and confirmed restart or exit, retry, nested review, and eligible Next Level. A single version-1 transaction queue protects both modes against duplicate attempt IDs and replay XP. Demo Maze Level 1 and existing Catcher receipts survive the upgrade.
- Next checkpoint is analyzer, all tests, and the Android check. Record actual runtime results under 10F.

### Living Maze technical specification

| Stage | Levels | Grid | Bays | Lives |
| --- | --- | --- | --- | --- |
| Garden Foundations | First Garden Path, Material Discovery, Recycling Crossroads, Five-Way Garden, Botanical Challenge | 7 × 9 | 2 to 5 | 5 |
| Coastal Labyrinth | Coastal Routes, Seaside Sorting, Lagoon Crossroads, Mangrove Pathways, Coastal Labyrinth | 9 × 11 | 5 | 5 |
| Research Gardens | Research Entrance, Greenhouse Junction, Material Investigation, Botanical Network, Research Challenge | 11 × 13 | 5 | 4 |
| Living Maze Mastery | Master Garden, Hidden Pathways, Eco Navigation Trial, Labyrinth Expert, Living Maze Master | 11 × 15 | 5 | 3 |

`lib/maze/maze_levels.dart` supplies policy and ordered campaign definitions. A growing-tree carving pass creates a connected path network. The stage controls shortcut density. Destinations have separate terminal bays, and breadth-first search verifies that each is reachable without triggering another one. The renderer and hit testing share the centered board rectangle and square cell scale. The 0.17-cell collision half-width conservatively contains the logical item, and the 0.36-cell destination radius is checked during movement. Releasing preserves the last coordinate. Only the pointer that acquired the item may move it.

A 3-second countdown precedes play. The in-level ticker counts active gameplay and delivery feedback. Pausing or backgrounding stops the ticker and clears pointer ownership. A round-robin material deck covers every configured bay before reshuffling. Correct deliveries start at 100 points. Incorrect deliveries deduct 25 points and one life, floor the score at zero, and reset the combo. From Level 4 the combo multipliers are 1.2× at three, 1.5× at five, and 2× at ten. A clear requires the level’s correct-delivery count, target score, and minimum accuracy with time and at least one life remaining.

Accuracy divides correct by correct plus incorrect. An item active at timeout is unfinished and omitted from that denominator. Star one requires a clear. Star two requires the configured higher accuracy and at least two lives. Star three requires perfect delivery accuracy, all starting lives, and at least 20 points above the target. XP begins at 90 and increases by 10 per level, once per first clear. Highest stars and personal best are projected from receipts on every lobby refresh. The seeded demo clear for Maze Level 1 remains mapped to `maze-l1`.

Maze’s version-1 local receipt includes the mode, stable level and stage IDs, attempt identity, timestamps, score, stars, granted XP, remaining lives, best combo, failure reason, and ordered deliveries with item ID, snapshot name and artwork, nullable selected bay, expected bay, elapsed time, score change, and educational explanation. The same envelope holds the tutorial completion flag. The selected stage is retained on the open campaign route. Profile reload re-derives unlocks from published prerequisites.

A future backend should accept a versioned seed or authored closed grid with dimensions, start, and unique bay coordinates. Validate reachability and the item-to-bay mapping before publication. Include publication state, prerequisite IDs, objective thresholds, local art references, and independent Catcher and Maze classifications. Use authoritative remote attempt and reward verification before publishing leaderboards. The local repository only provides personal progression.

Primary source changes are the new `lib/maze/` module and `lib/models/maze_material.dart`, the existing catalog model and mapping, shared storage and lobby repositories, lobby navigation, Android audio bridge, bundled assets, and Flutter tests.

### Checkpoint 10F — Automated and Android verification

- Final `flutter analyze` reported no issues and all 49 Flutter tests passed. This includes all 39 pre-existing tests with the lobby assertions updated for the new campaign. Dedicated tests traverse legal routes and clear all 20 seeds, validate deterministic geometry and unreachable-layout rejection, verify fast-drag wall blocking, and exercise the shared progression store from new player through campaign completion.
- Device discovery found Pixel 6 at `emulator-5554` running Android 15, API 35. The normal multi-ABI debug APK built successfully. Available drive space before the build was about 11.3 GB.
- Android used the real game screens and injected touch events on a separate local verification profile. Opened Living Maze from Home, browsed all four stages and locked trails, completed the hold and hedge exercises, and launched Level 1. Completed both material deliveries with 200 points, 100% accuracy, three stars, and 90 XP. Opened review, returned with Android Back, and launched newly unlocked Level 2.
- On Level 2, backgrounded and reopened the app to check that it stayed paused, confirmed restart, then delivered to the wrong bays five times at a 320 × 568 logical viewport. Verified no-lives failure, retry, confirmed exit, selected Level 2 on return, and 90 XP plus one Maze clear after an app restart. The original display size was restored.
- Actual Android captures include [campaign](docs/screenshots/phase10-campaign.png), [training](docs/screenshots/phase10-training.png), [gameplay](docs/screenshots/phase10-gameplay.png), [victory](docs/screenshots/phase10-victory.png), [review](docs/screenshots/phase10-review.png), [compact gameplay](docs/screenshots/phase10-compact.png), and [failure](docs/screenshots/phase10-failure.png).

- Android touch playtests also completed one real delivery on each of Levels 6, 11, and 16. All five destinations were present, and each delivery produced a 100-point score and one correct delivery. These later-stage checks used a scoped launch fixture with no progression writes. [Five-bay mastery gameplay](docs/screenshots/phase10-mastery-gameplay.png)
- Physical performance benchmarking and audio/haptic hardware verification remain open. Engine tests covered all 20 complete routes. Android coverage included a complete Level 1 run, a Level 2 failure run, and sample deliveries on Levels 6, 11, and 16.
- Next development phase is **Phase 11 — Eco Quiz: Field Laboratory**.

- Restored and launched the normal EcoSort APK. Waste Catcher opened its existing campaign, launched its available trail, and responded to Android Back with its original Shift Paused screen.

- In the normal app, Games displayed 5 of 45 cleared overall and 1 of 20 for Living Maze on the existing demo profile. Its Continue action opened Living Maze. The final campaign capture uses this normal build, and the visible Pixel 6 was focused with EcoSort in the foreground.

---

## 11. Phase 11 — Eco Quiz: Field Laboratory (Recovered & Verified)

### Checkpoint 11A — Audit, Lint Fixes, & Lobby Test Alignment (Completed)
- Audited existing `lib/quiz/` implementation (`quiz_levels.dart`, `quiz_question.dart`, `quiz_bank.dart`, `quiz_repository.dart`, `quiz_session.dart`, `quiz_campaign.dart`, `quiz_tutorial.dart`, `quiz_game.dart`, `quiz_console.dart`, `quiz_challenge.dart`, `quiz_report.dart`, `quiz_style.dart`), `assets/art/quiz/` (`laboratory.jpg`, `foundations.jpg`, `materials.jpg`, `fieldwork.jpg`, `mastery.jpg`), `assets/audio/laboratory.wav`, and `LobbyNavigation` / `MockLobbyRepository` / `LocalSortingProgress` wiring.
- Resolved 6 analyzer diagnostics (1 unnecessary `!` warning in `lib/quiz/quiz_campaign.dart`, 5 `curly_braces_in_flow_control_structures` info lints across `lib/data/mock_lobby_repository.dart`, `lib/quiz/quiz_campaign.dart`, `lib/quiz/quiz_repository.dart`, and `lib/quiz/quiz_session.dart`).
- Updated `test/lobby_test.dart` and `test/maze_progress_test.dart` for the 60-level / 180-star combined campaign totals (20 Catcher + 20 Maze + 20 Quiz) and the live Field Laboratory `QuizCampaignScreen` route.

### Checkpoint 11B — Automated Verification (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> **No issues found!**.
- **Automated Tests:** Added `test/quiz_ui_test.dart` and ran full suite (`flutter test`) -> **58/58 passed** (0 failed, 0 skipped):
  - **Engine & Bank (`test/quiz_engine_test.dart`):** 120+ question bank validation, shared catalog classifications, asset manifest verification, all 6 question types (`visual`, `material`, `truth`, `scenario`, `matching`, `sequence`), deterministic selection across all 20 levels, matching/sequence validation, timer freeze during feedback/pause, and unanswered timeout handling.
  - **UI, Tutorial, Gameplay, Results & Persistence (`test/quiz_ui_test.dart`):** Sequential `quiz-l1`..`quiz-l20` unlocking, duplicate-XP replay guard, `quizTutorialCompleted` persistence, `QuizCampaignScreen` 4-stage navigation, `QuizTutorialScreen` interactive practice & skip, `QuizGameScreen` across all 6 challenge types, specimen zoom inspection, pause/settings/resume, Android lifecycle background auto-pause without auto-resume, `QuizReport` victory/failure states, `QuizReviewScreen` filters & evidence, and compact `320x568` layout at `1.25x` text scale.

### Checkpoint 11C — Android Runtime Verification & Status Summary (Completed)
- **Android Runtime Verified (`emulator-5554`, Pixel 6 Android 15 API 35):** Built `build\app\outputs\flutter-apk\app-debug.apk`, installed and launched `org.ecosort.ecosort/.MainActivity` with 0 error-level `flutter`/`AndroidRuntime` `logcat` entries. Opened **Field Laboratory** from the Home map (`docs/screenshots/phase11-campaign.png`) and launched **Mission 3: Four Waste Classifications** (`docs/screenshots/phase11-gameplay.png`) showing the live HUD, HD laboratory backdrop, specimen inspection dial, and options.
- **Unverified on Physical Hardware:** Physical device audio output (`laboratory.wav` / SoundPool cues) and hardware vibration remain outside headless emulator verification (exercised via `SortingAudio` preferences and automated tests).
- **Next Recommended Phase:** **Phase 12** (do not start automatically).

---

## 12. Phase 12 — Interactive Waste Guide & Eco Archive System

### Checkpoint 12A — Architecture, Artwork, & Implementation (Completed)
- **Feature Structure (`lib/guide/`):**
  - `models/archive_models.dart`: `DiscoveryState` (`undiscovered`, `discovered`, `learning`, `mastered`), configurable `MasteryPolicy` (`minAttempts: 5`, `minAccuracyPercent: 80`, `minCorrect: 3`), `SpecimenStats`, `ArchiveSpecimen`, `ClassificationGuide`, `ArchiveStatusFilter`, `ArchiveSort`, `LearningRecommendation`, `ArchiveSnapshot`.
  - `data/archive_catalog_data.dart`: Educational metadata for all 4 official `WasteClassification` streams (`Biodegradable`, `Recyclable`, `Residual`, `Special Waste`) grounded in Philippine RA 9003 / DENR-EMB source segregation with local LGU/MRF acceptance notes, plus supplemental specimen metadata (`keywords`, `commonSources`, `preparation`, `recyclingConsiderations`, `commonMistakes`).
  - `services/archive_evidence.dart`: `ArchiveEvidenceExtractor` aggregating item-level encounters, correct/incorrect/missed counts, and timestamps across Waste Catcher (`events`), Living Maze (`deliveries`), and Eco Quiz (`visual`, `material`, `matching` item outcomes only — never fabricating stats from `truth`/`scenario`/`sequence` or overall quiz scores), deduplicated by `SortingReceipt.id`, plus deterministic `recommendations()`.
  - `data/archive_repository.dart`: `EcoArchiveRepository` & `LocalEcoArchiveRepository` consuming the shared `WasteItemRepository` (all 40 enabled catalog specimens) and `LocalSortingProgress` (`archiveBookmarks` and `archiveRecentViews` capped at 20 deduplicated entries in the version-1 envelope without altering campaign XP, stars, or unlocks).
  - `eco_archive_flow.dart`: Nested `Navigator` hosted inside the `Guide` tab of `LobbyScreen` (`lib/home/lobby_screen.dart`), keeping the single `OutpostNavigation` dock active on `Guide` and supporting Android system back navigation.
  - **Screens (`lib/guide/screens/`):** `EcoArchiveScreen`, `ClassificationLibraryScreen`, `ClassificationDetailScreen`, `SpecimenLibraryScreen` (lazy `ListView.separated`, case-insensitive search, status/classification/material filters, 4 sort modes, empty state), `SpecimenDetailScreen` (pedestal inspection stage, `InteractiveViewer` pinch-to-zoom/pan/reset/close, Catcher/Maze/Quiz mapping, personal stats, bookmark toggle, related specimens), `DiscoveryCollectionScreen`, `LearningJournalScreen`, and `QuickReferenceScreen`.
- **Artwork Assets (`assets/art/guide/`, registered in `pubspec.yaml`):**
  - Generated 6 original 16:9 Tideglass Outpost illustrations: `archive_hero.jpg`, `class_biodegradable.jpg`, `class_recyclable.jpg`, `class_residual.jpg`, `class_special.jpg`, and `specimen_pedestal.jpg`.
- **Shared Catalog & Regression Protection:** Extended `WasteItemRepository` (`lib/data/waste_item_repository.dart`) with `all()`. Retained all 60 campaign levels and 180 maximum stars.

### Checkpoint 12B — Automated & Android Runtime Verification (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> **No issues found!**.
- **Automated Tests:** Added `test/archive_test.dart` and updated `test/lobby_test.dart` (`nav-guide` opens `Eco Archive`). Full suite (`flutter test`) -> **62/62 passed** (0 failed, 0 skipped), covering all 40 specimens, asset manifest, Catcher/Maze/Quiz evidence & mastery thresholds, duplicate attempt prevention, bookmark/recent persistence, search/filters, zoom inspection, Learning Journal, Quick Reference, Android back, and compact `320x568` at `1.25x` text scale.
- **Android Runtime Verified (`emulator-5554`, Pixel 6 Android 15 API 35):** Built `build\app\outputs\flutter-apk\app-debug.apk`, installed and launched `org.ecosort.ecosort/.MainActivity` with 0 error-level `flutter`/`AndroidRuntime` `logcat` entries. Verified live `EcoArchiveScreen` (`docs/screenshots/phase12-archive.png`), `SpecimenLibraryScreen` (`docs/screenshots/phase12-specimens.png`), and `SpecimenDetailScreen` (`docs/screenshots/phase12-specimen-detail.png`) displaying real recorded gameplay statistics (`19/40` discovered).
- **Future Backend API Mapping:** Future backend should serve `WasteItemDefinition` fields + `SpecimenSupplementalInfo` + `ClassificationGuide` content keyed by stable `item.id` and `WasteClassification.name`, sync `archiveBookmarks` / `archiveRecentViews` per player profile, and compute/verify `SpecimenStats` from authoritative attempt receipts keyed by `sessionId`.
- **Next Recommended Phase:** **Phase 13** (do not start automatically).

---

## 13. Phase 13 — Outpost Records: Leaderboard & Competitive Ranking System

### Checkpoint 13A — Ranking Architecture, Policy, & Artwork (Completed)
- **Feature Structure (`lib/leaderboard/`):**
  - `models/leaderboard_models.dart`: `RankingMode` (`overall`, `catcher`, `maze`, `quiz`), `RankingPeriod` (`daily`, `weekly`, `monthly`, `allTime`), `RankingAvailability` (`online`, `offlineCached`, `localOnly`, `unavailable`), `RankingSession`, `ModeRankingStats`, `LeaderboardEntry`, `PersonalRankingSummary`, `LeaderboardQuery`, `LeaderboardSnapshot`.
  - `services/ranking_period.dart`: `RankingPeriodCalculator` using provisional **Asia/Manila (UTC+08:00)** inclusive-start / exclusive-end boundaries (`daily`, Monday-start `weekly`, `monthly`, `allTime`), handling midnight, month-end, year transitions, and null-timestamp rejection.
  - `services/ranking_policy.dart`: `RankingPolicy` (`v1.0`) enforcing `completed == true`, excluding tutorials, practice drills, failed runs, abandoned runs, and duplicate `sessionId` submissions; summing eligible scores; computing aggregate accuracy from underlying recorded outcomes (with `null` for 0 denominators); and tie-breaking by `1. Higher Total Score -> 2. Higher Accuracy -> 3. Earlier Achievement Time -> 4. Stable publicPlayerId`.
  - `data/ranking_session_adapter.dart`: `RankingSessionAdapter` converting recorded `SortingReceipt` sessions across Waste Catcher (`correct / (correct + incorrect + missed)`), Living Maze (`correct / (correct + incorrect)`), and Eco Quiz (`correct / answered` or stored percentage).
  - `data/leaderboard_repository.dart` & `data/local_leaderboard_repository.dart`: `LeaderboardRepository` interface and `LocalLeaderboardRepository` returning `RankingAvailability.localOnly`, empty `entries` (zero fabricated competitors), `officialRank: null` (no fake Rank 1), and accurate `PersonalRankingSummary` from recorded gameplay receipts.
  - `outpost_records_flow.dart` & `screens/{leaderboard_screen,personal_ranking_screen,competitor_detail_screen,ranking_rules_screen}.dart` & `widgets/leaderboard_widgets.dart`: Nested `Navigator` hosted inside the `Leaderboard` tab of `LobbyScreen` (`lib/home/lobby_screen.dart`), keeping `OutpostNavigation` visible and `Leaderboard` highlighted.
- **HD Artwork (`assets/art/leaderboard/`, registered in `pubspec.yaml`):**
  - Generated 2 original 16:9 Tideglass Outpost illustrations: `records_hall_hero.jpg` and `champions_podium_bg.jpg` (paired with existing station art for mode-specific banners).
- **Backend Contract:** Documented proposed REST API (`GET /api/leaderboard`), query/response schema, accuracy semantics, timezone, tie-breaking, and server-validation requirements in `docs/LEADERBOARD_INTEGRATION.md`.

### Checkpoint 13B — Automated & Android Runtime Verification (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> **No issues found!** (`1.5s`).
- **Automated Tests:** Added `test/leaderboard_test.dart` and verified full suite (`flutter test`) -> **67/67 passed** (0 failed, 0 skipped), covering ranking eligibility, deduplication, replay scoring, accuracy aggregation, tie-breaking, Asia/Manila period boundaries, `RankingSessionAdapter`, `LocalLeaderboardRepository`, `OutpostRecordsFlow` navigation, mode/period filters, rules, personal details, test-only preview podium (`1..3+` entries) and `CompetitorDetailScreen` at `320x568` and `1.25x` text scale.
- **Android Runtime Verified (`emulator-5554`, Pixel 6 Android 15 API 35):** Built `build\app\outputs\flutter-apk\app-debug.apk`, installed, and launched `org.ecosort.ecosort/.MainActivity` with 0 error-level `flutter`/`AndroidRuntime` `logcat` entries. Verified live `Outpost Records` (`docs/screenshots/phase13-leaderboard-main.png`), period/mode filtering (`docs/screenshots/phase13-leaderboard-catcher.png`), `Ranking Rules & Eligibility` (`docs/screenshots/phase13-ranking-rules.png`), and `Personal Performance` (`docs/screenshots/phase13-personal-performance.png`).
- **Remaining Limitations:** Online multiplayer rankings remain unavailable until the shared PHP REST backend is connected; physical device audio/vibration remain outside headless emulator verification.
- **Next Recommended Phase:** **Phase 14 — Player Profile, Game History & Settings** (do not start automatically).

---

## 14. Phase 14 — Player Record: Headquarters, Analytics, & Game History

### Checkpoint 14A — Architecture, Identity Persistence, & HD Artwork (Completed)
- **Feature Structure (`lib/profile/`):**
  - `models/profile_models.dart`: `ExplorerAvatarOption` (`explorerAvatars`: `mika`, `kai`, `amara`, `mateo`, `lin`), `careerTitleForLevel()`, `PerformancePeriod`, `HistoryStatusFilter`, `HistorySort`, `GameHistoryEntry`, `PerformanceTrendPoint`, `PerformanceSnapshot`, `StationMasteryData`, `PersonalRecordItem`, `CategoryInsight`, `ProfileSnapshot`.
  - `services/profile_analytics.dart`: `ProfileAnalyticsService` aggregating deduplicated `SortingReceipt` records (excluding `practice`/`tutorial`), weighted accuracy with zero-denominator `null` safety, Asia/Manila (`UTC+08:00`) period filters, station mastery breakdowns, completed-only personal records, and `< 5` attempt confidence-gated classification/material insights.
  - `data/profile_repository.dart`: `ProfileRepository` & `LocalProfileRepository` reading `LobbyData`, `ArchiveSnapshot`, and `LocalSortingProgress` receipts, and persisting `displayName` + `avatarId` via `savePlayerProfile()`.
  - `player_record_flow.dart`: Nested `Navigator` hosted as tab index 4 (`LobbyDestination.profile`) in `LobbyScreen` (`lib/home/lobby_screen.dart`), keeping `OutpostNavigation` visible and supporting Android system back navigation.
  - **Screens (`lib/profile/screens/`):** `ProfileHqScreen`, `EditProfileScreen` (2–24 char validation + 5-portrait gallery), `CareerProgressionScreen`, `PerformanceAnalyticsScreen` (mode/period chips + custom-painted `_ScoreTrendPainter`), `StationMasteryScreen`, `GameHistoryScreen` (search, mode/status filters, 4 sorts, empty state), `HistoryDetailScreen` (read-only mission report, evidence rows, fallback for legacy receipts, `Replay Mission`), `PersonalRecordsScreen`, and `LearningInsightsScreen`.
- **Shared Identity Propagation:** Extended `PlayerSummary` (`lib/models/lobby_data.dart`) with `avatarId` and `avatarAsset`, persisted `envelope['playerProfile']` in `LocalSortingProgress` (`lib/data/local_sorting_progress.dart`), loaded it in `MockLobbyRepository`, and wired `LobbyHud` (`lib/home/lobby_hud.dart`) and `LocalLeaderboardRepository` (`lib/leaderboard/data/local_leaderboard_repository.dart`) to use `player.avatarAsset`.
- **HD Artwork (`assets/art/profile/`, registered in `pubspec.yaml`):**
  - Generated `hq_hero.jpg` and 4 new explorer portraits (`avatar_kai.jpg`, `avatar_amara.jpg`, `avatar_mateo.jpg`, `avatar_lin.jpg`) paired with `assets/art/mika.webp` (5 total bundled portraits).
- **Backend Contract:** Documented in `docs/PROFILE_INTEGRATION.md`.

### Checkpoint 14B — Automated & Android Runtime Verification (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> **No issues found!** (`1.7s`).
- **Automated Tests:** Updated `test/lobby_test.dart` for the live `PlayerRecordFlow` tab and added `test/profile_test.dart`. Full suite (`flutter test`) -> **71/71 passed** (0 failed, 0 skipped), covering profile persistence & Home HUD propagation, weighted accuracy, zero denominators, Asia/Manila period filters, deduplication, completed-only personal records, all 9 HQ screens, history search/detail/empty state, and compact `320x568` at `1.25x` text scale.
- **Android Runtime Verified (`emulator-5554`, Pixel 6 Android 15 API 35):** Built `build\app\outputs\flutter-apk\app-debug.apk`, installed, and launched `org.ecosort.ecosort/.MainActivity` with 0 error-level `flutter`/`AndroidRuntime` `logcat` entries. Verified live `ProfileHqScreen` (`docs/screenshots/phase14-hq.png`), `EditProfileScreen` (`docs/screenshots/phase14-edit.png`), avatar propagation to Home HUD (`docs/screenshots/phase14-home.png`), `CareerProgressionScreen` (`docs/screenshots/phase14-career.png`), `PerformanceAnalyticsScreen` (`docs/screenshots/phase14-analytics.png`), `StationMasteryScreen` (`docs/screenshots/phase14-mastery.png`), `GameHistoryScreen` (`docs/screenshots/phase14-history.png`), `HistoryDetailScreen` (`docs/screenshots/phase14-history-detail.png`), `PersonalRecordsScreen` (`docs/screenshots/phase14-records.png`), and `LearningInsightsScreen` (`docs/screenshots/phase14-insights.png`).
- **Next Recommended Phase:** **Phase 15** (do not start automatically).

### Checkpoint 14A-Refinement — Performance Analytics Visual & Functional Upgrade (Completed)
- **Visual & UX Improvements (`lib/profile/screens/performance_analytics_screen.dart`):**
  - Added a **Tideglass Telemetry Hero Banner** reusing bundled HD station/HQ artwork (`hq_hero.jpg`, `sorting_depot.jpg`, `maze_hero.jpg`, `laboratory.jpg`) with dual **Accuracy** and **Clear Rate** circular gauges.
  - Replaced horizontally clipped filter strips with full-visibility `Wrap` **Station Filter** (`Overall`, `Waste Catcher`, `Living Maze`, `Eco Quiz`) and **Time Window** (`All Time`, `Today`, `Last 7 Days`, `Last 30 Days`) HUD pills.
  - Redesigned **Performance Overview** with `Total Score`, `Best Score`, `Avg Score` highlight cards, readable supporting telemetry, and a proportional Correct/Incorrect/Missed action bar.
  - Upgraded **Score Trend** and added **Accuracy Trend** with Y-axis ticks, X-axis session labels, 80% mastery reference line, gradient area fills, tap-to-inspect nodes + callout cards, and graceful empty/single-session/unavailable-accuracy handling.
  - Added **Session Completion Breakdown**, **Game Mode Comparison** (using comparable Accuracy & Clear Rate metrics), and **Performance Insights** (strongest station, station needing practice, evidence-based observations, and Eco Archive recommendations).
- **Analytics Model & Service Fixes (`profile_models.dart`, `profile_analytics.dart`, `player_record_flow.dart`):**
  - Fixed chronological recent-10 trend slicing (`entries.take(10).toList().reversed`), enriched `PerformanceTrendPoint` with mission metadata, and added `computeModeComparisons()` and `computePerformanceInsights()`.
- **Verification:** `flutter analyze --no-pub` -> **No issues found!**, `flutter test` -> **73/73 passed**, and Android emulator (`emulator-5554`) runtime verified with 0 `logcat` errors (`docs/screenshots/phase14a-analytics-overview.png`, `docs/screenshots/phase14a-analytics-score-trend.png`, `docs/screenshots/phase14a-analytics-comparison.png`).

---

## 15. Phase 15 — Hall of Honors: Achievement, Trophy & Reward System

### Checkpoint 15A — Architecture, Catalog, Persistence, & UI (Completed)
- **Feature Structure (`lib/achievements/`):**
  - `models/achievement_models.dart`: `AchievementCategory` (8), `AchievementRarity` (4), `AchievementLifecycle` (`locked`, `inProgress`, `unlocked`, `rewardAvailable`, `rewardClaimed`), `AchievementRewardType` (`title`, `seal`, `trophy`), `AchievementDefinition`, `AchievementUnlockRecord`, `RewardClaimRecord`, `AchievementSnapshot`, `AchievementStateFilter`, `AchievementSort`.
  - `data/achievement_catalog.dart`: 38 validated achievements (`A01`–`A06`, `B01`–`B06`, `C01`–`C06`, `D01`–`D06`, `E01`–`E05`, `F01`–`F04`, `G01`–`G02`, `H01`–`H03`) including 6 major trophies and 12 cosmetic rewards (`catalogVersion: 1`).
  - `services/achievement_evaluator.dart`: `AchievementEvaluator` extracting evidence from `LobbyData`, `ArchiveSnapshot`, and deduplicated `SortingReceipt`s (excluding `practice`/`tutorial`), evaluating single- and multi-condition requirements, and selecting spotlight achievements.
  - `data/achievement_repository.dart` & `lib/data/local_sorting_progress.dart`: `LocalAchievementRepository` persisting `achievementUnlocks`, `rewardClaims`, `featuredHonorId`, `acknowledgedAchievementNotifications`, and `achievementCatalogVersion` inside the existing version-1 serialized envelope, with idempotent historical reconciliation and atomic duplicate-claim protection.
  - `hall_of_honors_flow.dart` & `screens/{hall_of_honors_screen,achievement_collection_screen,achievement_category_screen,achievement_detail_screen,trophy_gallery_screen,reward_collection_screen}.dart` & `widgets/honors_widgets.dart`: Custom-painted metallic `AchievementMedallion`s, pinch-to-zoom inspection stage, search/state/rarity/category/sort filters, Trophy Gallery, Reward Collection, Featured Honor toggle, and `SortingAudio` feedback.
- **App Integration:** Added Hall of Honors shortcut + live badge count to `LobbyHud` (`lib/home/lobby_hud.dart`), evaluation & unlock notification hook in `LobbyScreen` (`lib/home/lobby_screen.dart`), and summary tile in `ProfileHqScreen` (`lib/profile/screens/profile_hq_screen.dart`) without adding a 6th bottom nav tab.
- **Backend Contract:** Documented in `docs/ACHIEVEMENT_INTEGRATION.md`.

### Checkpoint 15B — Automated & Android Runtime Verification (Completed)
- **Analyzer:** `flutter analyze --no-pub` -> **No issues found!** (`1.9s`).
- **Automated Tests:** Added `test/achievements_test.dart` and updated `test/profile_test.dart` (`scrollUntilVisible`). Full suite (`flutter test`) -> **77/77 passed** (0 failed, 0 skipped).
- **Android Runtime Verified (`emulator-5554`, Pixel 6 Android 15 API 35):** Built `build\app\outputs\flutter-apk\app-debug.apk`, installed, and launched `org.ecosort.ecosort/.MainActivity` with 0 error-level `flutter`/`AndroidRuntime` `logcat` entries. Captured & inspected `docs/screenshots/phase15-home.png`, `docs/screenshots/phase15-hall-of-honors.png`, `docs/screenshots/phase15-trophy-gallery.png`, `docs/screenshots/phase15-reward-collection.png`, `docs/screenshots/phase15-achievement-collection.png`, and `docs/screenshots/phase15-achievement-detail.png`.
- **Remaining Limitations:** Image-generation quota (`RESOURCE_EXHAUSTED`, HTTP 429) prevented generating new 3D badge/hall illustrations (mitigated with existing Tideglass Outpost HD environments and custom-painted metallic `AchievementMedallion`s); remote backend sync and physical device audio/vibration remain outside local/emulator verification.
- **Next Recommended Phase:** **Phase 16** (do not start automatically).

### Checkpoint 15A Recovery — Navigation Fix, Asset Audit, Visual Polish & Regression Verification (Completed)
- **Navigation Fix Verified (`lib/achievements/hall_of_honors_flow.dart`):** Confirmed root cause of the *Continue to Archive* black screen was an extra `Navigator.of(context).pop()` following `Navigator.of(context).popUntil((r) => r.isFirst)` (which popped the root `LobbyScreen` route). `_continueForCategory()` now pops back to the root `LobbyScreen` route via `popUntil((r) => r.isFirst)` and invokes the destination callback (`EcoArchive` / `Guide` tab, `Games` tab, or direct campaign route). Verified from both **Home Lobby** and **Profile HQ** with zero black screens and intact Android Back behavior.
- **Artwork Path Audit & Fixes:**
  - Confirmed `lib/achievements/models/achievement_models.dart` uses valid bundled assets (`assets/art/stations/catcher.webp` for Sorting Depot and `assets/art/maze/living-maze.jpg` for Living Maze).
  - Fixed two broken asset paths in `lib/profile/screens/performance_analytics_screen.dart` (`assets/art/arena/sorting_depot.jpg` -> `assets/art/stations/catcher.webp`, and `assets/art/maze/maze_hero.jpg` -> `assets/art/maze/living-maze.jpg`).
- **Hall of Honors Visual Polish:**
  - Upgraded `_MedallionPainter` in `lib/achievements/widgets/honors_widgets.dart` with multi-stop specular bevel rims, dark inner grooves, directional radial sheen, 12-tick laurel rings for Trophy/Legendary medallions, and `epic` rarity glow.
  - Refined `HallOfHonorsScreen` (`_CategoryBannerTile` left accent bars, horizontal left-gradient overlays, inline progress bars, hero backdrop shade `0.84`), `AchievementCategoryScreen` (inline progress bar, `0.84` backdrop shade, higher-contrast subtitle text), and `TrophyGalleryScreen` (`0.74` card aspect ratio).
- **Automated Verification:**
  - `flutter analyze --no-pub` -> **No issues found!**.
  - `flutter test --no-pub` -> **85/85 passed** (0 failed, 0 skipped), expanding `test/achievements_test.dart` with navigation regression tests from Home & Profile HQ, station destinations (`WasteCatcherLevelScreen`, `MazeCampaignScreen`, `QuizCampaignScreen`, `GamesScreen`), Android Back, repeated/rapid-tap safety, asset existence checks, and featured honor persistence.
- **Android Build & Runtime Verification (`emulator-5554`, Pixel 6 Android 15 API 35):**
  - Built `build\app\outputs\flutter-apk\app-debug.apk` and installed without clearing player data (`org.ecosort.ecosort`), with 0 `Error`/`Exception`/`FATAL` `logcat` entries.
  - Verified Walkthroughs A–D: *Continue to Archive* from Home and Profile HQ (`Guide` tab selected), *Archive Library*, *Sorting Depot*, *Living Maze*, *Field Laboratory*, reward claiming (`Trail Starter` & `Maze Wayfinder Seal`), featured honor (`First Expedition`) propagation to Profile HQ, and persistence across force-stop/relaunch.
  - Captured screenshots in `docs/screenshots/`: `phase15a-hall-of-honors.png`, `phase15a-refined-categories.png`, `phase15a-archive-category.png`, `phase15a-continue-to-archive-fixed.png`, `phase15a-archive-library.png`, `phase15a-sorting-depot-navigation.png`, `phase15a-living-maze-navigation.png`, `phase15a-eco-quiz-navigation.png`, and `phase15a-profile-honors.png`.
- **Remaining Visual-Art Limitations:** Image-generation quota (`RESOURCE_EXHAUSTED`, HTTP 429) remained unavailable; no original 3D artwork was generated during Phase 15A recovery (existing Tideglass Outpost HD artwork and custom-painted medallions were refined instead).

---

## 16. Phase 16 — Outpost Control Center: Settings, Preferences, Accessibility, Audio & Graphics (Completed)

### Milestones 16.1–16.9 — Architecture, Persistence, Audio/Graphics, Accessibility & Integration
- **Feature Structure (`lib/settings/`):**
  - `models/` (`settings_enums.dart`, `app_settings.dart`, `settings_defaults.dart`, `waste_classification_ext.dart`): Immutable `AppSettings` (`schemaVersion: 1`) covering Audio & Haptics (master/music/SFX enabled & volume sliders, interface sounds, haptics), Graphics & Display (`Battery Saver`, `Balanced`, `High Quality`, `Custom` preset resolution, particles, environmental animations, interface animations), Gameplay Preferences (tutorial guidance, contextual hints, sorting feedback, exit/restart confirmations), Accessibility (`Standard`/`Large`/`Extra Large` text scale, high contrast, reduced motion, enhanced waste identification), and Notifications (achievement unlock alerts, reward availability alerts, learning recommendations).
  - `data/` (`settings_repository.dart`, `local_settings_repository.dart`): `LocalSettingsRepository` + `AndroidSettingsStorage` persisting JSON under `app-settings-<profile>` in `SharedPreferences("ecosort-local")` via `MethodChannel('ecosort/local')`, isolated from `campaign-<profile>` progression data, with legacy `readPreferences`/`writePreferences` migration and serialized writes.
  - `services/settings_controller.dart`: Reactive `SettingsController` (`ChangeNotifier`) + `SettingsScope` (`InheritedNotifier`) with debounced slider writes (`180ms`), immediate toggle/preset persistence, and double-tap-guarded `restoreDefaults()`.
  - `outpost_control_center_flow.dart` & `screens/` (`control_center_screen.dart`, `audio_settings_screen.dart`, `graphics_settings_screen.dart`, `gameplay_settings_screen.dart`, `accessibility_settings_screen.dart`, `notification_settings_screen.dart`, `data_storage_screen.dart`, `help_support_screen.dart`, `about_ecosort_screen.dart`) & `widgets/settings_widgets.dart`.
- **App-Wide & Native Integration:**
  - `EcoSortApp` (`lib/app.dart`) & `GameTheme.themeFor` (`lib/theme/game_theme.dart`): Live reactive text scaling, high-contrast theme & border strengthening, and `MediaQuery.disableAnimations` under Reduced Motion.
  - `SortingAudio` (`lib/waste_catcher/gameplay/sorting_audio.dart`) & `MainActivity.kt`: Volume-scaled `SoundPool` cues (`0.75f * effectiveVolume`) and `MediaPlayer` music (`0.28f * effectiveVolume`), plus live `setMusicVolume` updates.
  - `LobbyHud` (`lib/home/lobby_hud.dart`), `LobbyScreen` (`lib/home/lobby_screen.dart`), `TideglassArtwork` (`lib/home/world_map.dart`), and `ProfileHqScreen` (`lib/profile/screens/profile_hq_screen.dart`): Added Outpost Control Center entry points from Home HUD and Profile HQ without adding a 6th bottom nav tab; respected notification and environmental animation preferences.
  - In-game quick settings (`lib/waste_catcher/gameplay/pause_views.dart`, `sorting_overlays.dart`, `sorting_arena.dart`): Bidirectional `PauseSettingsView` sync across Waste Catcher, Living Maze, and Eco Quiz, plus `confirmExitMission` / `confirmRestartMission` and `enhancedWasteIdentification` bin code badges.
- **Backend Readiness:** Documented in `docs/SETTINGS_INTEGRATION.md`.

### Milestone 16.10 — Automated & Android Runtime Verification
- **Analyzer:** `flutter analyze --no-pub` -> **No issues found!** (`2.3s`).
- **Automated Tests:** Added `test/settings_test.dart` (13 unit, persistence, widget, and integration tests) and ran full suite (`flutter test --no-pub`) -> **98/98 passed** (0 failed, 0 skipped).
- **Android Build & Emulator (`emulator-5554`, Pixel 6 Android 15 API 35):** Built `build\app\outputs\flutter-apk\app-debug.apk` (`27.0s`), installed without clearing data (`org.ecosort.ecosort`), launched cleanly with 0 error-level `flutter`/`AndroidRuntime` `logcat` entries, and captured screenshots in `docs/screenshots/phase16-*.png`.
- **Remaining Limitations:** No new artwork was generated (existing bundled Tideglass Outpost HD artwork was reused); physical device speaker output and vibration strength remain outside headless emulator verification; remote push notifications and cloud settings sync await the future backend phase.

## 17. Phase 17 development checkpoints

| Milestone | Checkpoint |
| --- | --- |
| 17.1 Audit | Confirmed the Phase 16 baseline passed the analyzer and all 98 tests. Recorded the existing emulated campaign and settings values by SHA-256 before installing Phase 17. |
| 17.2 Branding | Bundled the approved transparent EcoSort wordmark and prepared a clean portrait outpost scene and matching turtle cutout from the supplied art direction. |
| 17.3 Startup | Added startup stages, schema-checked local session recovery, retry, and a route gate. |
| 17.4 Entry and authentication | Built the welcome, login, registration, recovery, and guest entry screens with live forms and a typed unavailable-service provider. |
| 17.5 Guest persistence | Added stable local identifiers, retained the legacy campaign key, and protected campaign data during sign-out. |
| 17.6 Identity and avatars | Added a display-name setup form and portrait picker using the existing five avatar IDs. |
| 17.7 Onboarding | Added six resumable chapters and isolated sample exercises. |
| 17.8 Account Management | Added the account screen and confirmation to the Player Record Headquarters. |
| 17.9 Cross-module integration | Connected the existing editor, Help & Support, settings, audio, and accessibility to the expedition flow. |
| 17.10 Verification | Analyzer clean, 111 tests passed, Android debug APK built and installed in place. The walkthrough and screenshot index are linked below. |

### Phase 17 verification and handover

- The analyzer was clean and all 111 tests passed, including 98 existing tests and 13 new Phase 17 tests.
- The debug APK built and was installed without clearing application data on emulator-5554. The standard build restored Mika Reyes at level 3 with 1,360 XP and 17 stars.
- The campaign and settings values from the original installation were byte-for-byte identical after the verified migration and isolated walkthrough.
- An isolated guest completed all six chapters, resumed an interrupted tour, and safely signed out and resumed the same local ID. Replay opened from both Account Management and Help & Support.
- Live Android smoke tests opened and paused a level in Waste Catcher, Living Maze, and Eco Quiz. Eco Archive, Outpost Records, Player Record, Hall of Honors, and Outpost Control Center also opened on Android.
- The [verification report](docs/PHASE17_VERIFICATION.md) indexes 22 actual Android captures and records known visual and device limitations. [Authentication](AUTHENTICATION_INTEGRATION.md), [onboarding](ONBOARDING_INTEGRATION.md), [migration](SESSION_MIGRATION.md), [backend contract](BACKEND_AUTH_CONTRACT.md), [branding](ECOSORT_BRANDING_GUIDE.md), and [mascot](MASCOT_ASSET_GUIDE.md) describe the implementation.

## 17A. Android branding, cinematic startup, and Login refinement

- Replaced the shared leaf launcher and Android 12+ system splash drawable with the approved turtle portrait. Packaged legacy density variants, round and adaptive alternatives, and a monochrome layer.
- Preserved the approved cinematic assets and layout. Startup paints the empty track, follows actual local milestones, and shows completion before handing off. Removed the fixed splash minimum and honored reduced motion.
- Removed Google, Facebook, and Apple controls, dialogs, the separator, and the provider contract. Login keeps email, registration, recovery, and Guest Mode.
- Ran the analyzer, 114 tests, and Android debug build sequentially. Installed in place to emulator-5554. The existing campaign and settings values stayed byte-for-byte identical.
- The [Phase 17A report](docs/PHASE17A_VERIFICATION.md) indexes the actual launcher, startup recording, loading frames, auth screens, and restored lobby.

## 17B. Cinematic opening motion

The opening scene uses the existing EcoSort wordmark, transparent turtle artwork, outpost environment, typography, and loading presentation. The only new runtime assets are a water-region mask and a four-frame tern atlas. The Welcome menu, sign-in, and session gate continue to use their existing routes.

### Implementation

- The foreground turtle shader samples the original transparent cutout. Its eye masks blend into the sampled skin, and the head, chest, shoulder, and hand use small local offsets. Displacement falls to zero above the planted feet. The original smile is used throughout. The small turtle in the wordmark remains part of the original static logo.
- The water shader follows a manually aligned RGB mask. Red covers selected lagoon water, green covers waterfall streams, and blue covers existing mist. Reflections, waterfall streaks, and fine displacement are limited to those masks. The source backdrop and its cover mapping are shared with the still scene. [Flutter fragment shader guidance](https://docs.flutter.dev/ui/design/graphics/fragment-shaders)
- The transparent tern atlas is 384 × 384. The four views share aligned body anchors and use a mix of wingbeats and glides. Their paths stay above the crest. High Quality uses a smaller, distant second bird and the mist channel.
- Balanced uses the three effects with updates capped around 30 Hz. High Quality can update around 60 Hz. Battery Saver and reduced motion use the original still artwork. Custom follows the interface, environmental, and particles switches. The opening uses repaint boundaries and a shared elapsed clock with separate effect phases. Ticking stops when the app loses foreground or the splash is removed.
- The mascot is a localized 2D texture animation. Its original silhouette and expression constrain motion to the eyes and small idle movements.

### Bird asset

The built-in imagegen tool produced the transparent artwork. The four views were aligned and packed into [tern-flight.png](assets/art/auth/tern-flight.png). The independently authored [water-region mask](assets/art/auth/water-regions.png) follows the existing background.

<details>
<summary>Bird sprite prompt</summary>

Create a production animation sprite sheet of ONE small realistic coastal white tern, 2 × 2 grid on a genuinely transparent background. Four frames of the same bird with precisely matching scale, torso placement, camera, markings, and silhouette proportions, flying RIGHT and seen in three-quarter ventral side profile, warm blue-sky daylight. Body white/light pearl underside, charcoal crown, subtly shaded grey primaries and dark wing tips, small slender dark beak, distinct natural forked tail, broad enough wing shape to read when shrunk. Realistic painted 3D adventure-game finish with natural anatomy and no outlines. Cell 1 top left: both wings gently swept up about 35 degrees. Cell 2 top right: same bird with wings extended near horizontal in glide, slightly angled to show wing planform. Cell 3 bottom left: same bird with wings down about 35 degrees, anatomy and facing unchanged. Cell 4 bottom right: same bird with wings neutral and slightly swept rearward, lower wing visible. Center every torso at the exact center of its own quadrant. The spread of any sprite must occupy at most 80% of its cell width and never touch the edges or cross into a neighboring cell. Transparent padding gaps, no guide lines, shadows, labels, environmental imagery, backgrounds, extra creatures, text, or watermarks. Asset is for a distant bird flying across the existing EcoSort tropical outpost.

</details>

### Verification

- Ran `flutter analyze --no-pub`, `flutter test --no-pub`, and `flutter build apk --debug`. The analyzer was clean and all 115 tests passed, including the Battery Saver and reduced-motion regression.
- Installed the APK in place on Pixel 6 `emulator-5554` and verified the Impeller OpenGLES renderer. The [standard cold-start recording](docs/screenshots/phase17b-startup.mp4) shows the existing loading indicator filling from empty to full, a tern crossing the sky, and the transition to Home.
- The [longer motion recording](docs/screenshots/phase17b-motion-detail.mp4) is actual emulator footage from an isolated High Quality verification build. It uses the production scene and an in-memory campaign read that takes several seconds so multiple ambient phases can be inspected. The deployed build uses its normal startup. Frame-by-frame inspection showed both eye closure and reopening, stable feet and crest, moving lagoon reflections and waterfall streaks, and timed wing poses. Timing was measured on the emulator only.
- The final standard APK was restored and left in the foreground. Mika Reyes retained 1,360 XP, 17 stars, and the original session ID. Existing campaign and settings values remained byte-for-byte identical. The restored app process reported no error-level Flutter or AndroidRuntime entries.

## 17D. Advanced progression, economy, and Home

### 17D.1 — Audit and architecture complete

- The Phase 17A Android branding and Phase 17B motion work are installed. The Phase 17C visual refinements are present on the main tabs, campaigns, training, and Profile Headquarters. The workspace has no Git metadata. No existing source or emulator data was reset.
- Baseline verification passed `flutter analyze --no-pub` and all 115 existing tests. Saved campaign and settings values were benchmarked on `emulator-5554` in `build/phase17d-baseline.json`.
- The existing level formula grants one level per 500 XP. First clears across the 60 levels offer 10,900 XP before daily rewards. Existing XP, synthetic legacy baseline values, stars, and session history retain their original interpretation. Ranks and milestone rewards will use thresholds reachable by playing the campaign.
- The Hall of Honors has 38 achievements and persists unlocks, claims, and featured honors in the same version 1 campaign record as session receipts. Phase 17D will add a versioned economy section to that player-specific record. Wallet, ownership, and related mutations will use the existing serialized write queue and one native commit.
- Next implementation step is 17D.2. Add the ledger, historical reconciliation from known completion state and actual receipts, and the reward hook at each validated campaign result. Keep the existing three gameplay XP APIs.

### 17D.2 — Wallet and gameplay rewards complete

- Added a per-player integer ledger with stable reward IDs, balance validation, and sequence-checked persistence. The existing campaign result commit writes the receipt and accepted rewards together. The 500-XP level curve and original result return types are preserved.
- Historical previews reconstruct one-time first clears, stars, verified flawless results, stages, and earned levels. They commit with the first economy action or campaign result. Legacy startup remains byte-for-byte read-only. No historical replay or daily rewards are minted.
- Configured 50 coins for a first clear, 20 per earned star, 30 for a first flawless run, 250 per stage, 100 per level, and 10 for eligible replays capped at 50 per Philippine day.
- Economy and expedition test runs passed 20 tests, including atomic failure recovery, replay caps, and the unchanged legacy migration test. Next is 17D.3 rank thresholds, cosmetic milestones, and the level celebration.

### 17D.3 — Rank and milestone rewards complete

- Rank thresholds are now Levels 1, 3, 6, 9, 13, 17 and 21. This fits a campaign that reaches Level 22 under the existing XP formula. Milestone equipment arrives at Levels 2, 3, 5, 7, 9, 12, 15, 18 and 21.
- Historical milestones grant ownership without replaying old celebrations. A new multi-level gain records each crossed entitlement once and queues the celebration for the return from the campaign route. Profile and Career Progression display the earned rank.
- Four economy and multi-level tests passed. Collection links and additional rank surfaces are integrated in the next milestones. Next is the catalog, purchase validation, and Eco Shop.

### 17D.4 — Catalog, purchasing and wallet checkpoint

- Added typed catalog IDs, shop rarity and category filtering, item inspection, confirmation with projected balance, and a purchase status screen with collection navigation.
- Valid purchase, concurrent duplicate, unavailable and insufficient purchases, interrupted commit recovery and transaction history now use the production serialized wallet.
- Next is 17D.5 collection validation. Gameplay previews will be extended with the actual equipment renderers in 17D.6.

### 17D.5 — Collection and equipment checkpoint

- Included items are automatically owned. Purchases and level rewards persist by stable ID with acquisition source and time. Collection search, category and rarity filters, equipped items and restore default are connected to the same state.
- The collection tests cover equipped defaults, owned purchases, unowned or mismatched equip requests, reload, and shop search. Complete outfits carry their supported accessories in the rendered art.
- Next is 17D.6. Apply immutable equipment snapshots to game route construction and keep the physics and scoring code intact.

### 17D.6 — Gameplay customization checkpoint

- ✓ 17D.6 Gameplay customization has the three bin families and four arcade environments in the Catcher renderer and four tinted Maze geometry themes in the live painter. Hitboxes, grid, paths, destinations, scoring and timers follow the original game state. The current 122-test suite passed, including all existing gameplay tests. Emulator art and input inspection remain in 17D.12.

### 17D.7 — Mascot and profile customization checkpoint

- ✓ 17D.7 Mascot and profile customization have eight wardrobe variants of the approved turtle, three new portraits, unlockable borders, banners and titles, and the original five default portraits. Complete outfits carry their own accessories. Avatar selection validates ownership, and the identity editor and collection share the same equipped portrait.

### 17D.8 — Daily Challenges checkpoint

- ✓ 17D.8 Daily Challenge tracks three templates against marked, validated campaign receipts. The Philippine day resets at midnight, with a two-day grace period and a 14-day history view. Claims post XP, coins and any level rewards together. Tests exercised duplicate claims, clock rollback, reset, and all-three bonus.

### 17D.9 — Hall of Honors integration checkpoint

- ✓ 17D.9 Hall of Honors keeps all 38 existing definitions and adds ledger/matched cosmetic rewards to existing claims using versioned entitlement IDs. Existing historical claims are reconciled without modifying their entries.

### 17D.10 — Approved Home redesign checkpoint

- ✓ 17D.10 Home now uses the approved composition, with the official logo and mascot, individually rendered controls and dynamically populated player, station, wallet and shortcut sections. New artwork is bundled under `assets/art/home/`. Runtime screenshots and responsive adjustments remain in 17D.12.

### 17D.11 — Cross-module propagation checkpoint

- ✓ 17D.11 Collection and Wallet are reachable from Headquarters. Profile, Account and the personal Leaderboard card read the same owned avatar and border. Campaigns receive an equipment snapshot when opened. Settings control motion, contrast and reward badge visibility through existing preferences.

### 17D.12 — Automated verification & Phase 17D-A premium UI upgrade

- **Priority 1 (Eco Shop, Collection, Wallet & Purchase UI):**
  - Added [`lib/economy/eco_shop_widgets.dart`](lib/economy/eco_shop_widgets.dart) with metallic `EcoCoinEmblem`, `EcoCoinPill`, `RarityPill`, branded `EcoPurchaseDialog` (replacing generic Material `AlertDialog`), and `EcoTransactionCard` ledger rows.
  - Upgraded [`lib/economy/eco_shop_screen.dart`](lib/economy/eco_shop_screen.dart) with a compact balance/navigation header, `_FeaturedShowcase` spotlight card, single-row horizontally scrollable `_CategoryStrip` (all 8 active cosmetic slots with icons), compact search/rarity/availability/sort bar, 2–3 column responsive `_CosmeticGrid` showcase cards with live `MazeThemePreview`, `ExplorerPortrait` border previews, and nameplate title previews, `_ActiveLoadoutCard` in My Collection, and `Lifetime Earned`/`Lifetime Spent` stat tiles in Wallet.
- **Priority 2 (Daily Challenges UI):**
  - Upgraded [`lib/economy/daily_screen.dart`](lib/economy/daily_screen.dart) with `daily.png` header artwork, `AnimatedMeter` daily mission progress bar, XP + EcoCoins reward pills, and `outpostGlass` Challenge History panels replacing generic Material `Card`/`ExpansionTile`.
- **Tests:** Added regression tests in `test/home_economy_test.dart` for the Featured Showcase, branded `EcoPurchaseDialog`, immediate equip flow, and `DailyScreen` (total 11 tests in `home_economy_test.dart`, 133 total across the suite).
- **Next (Priority 3):** Sequential `flutter analyze --no-pub`, `flutter test test/home_economy_test.dart --no-pub`, `flutter test --no-pub`, `flutter build apk --debug`, in-place `adb install -r` on `emulator-5554`, and full runtime screenshot & data-preservation walkthrough.
