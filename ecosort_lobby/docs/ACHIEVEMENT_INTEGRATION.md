# Phase 15 — Hall of Honors Integration & Backend Contract

This document defines the achievement catalog, evaluation rules, persistence format, reward policy, and proposed backend integration contracts for **Phase 15 — Hall of Honors** in **EcoSort — Tideglass Outpost**.

## 1. Achievement Catalog (`v1`, 38 Achievements)

- **Catalog Location:** `lib/achievements/data/achievement_catalog.dart` (`currentAchievementCatalogVersion = 1`).
- **8 Categories:**
  - `journey` (*Explorer's Journey*, `A01`–`A06`): Campaign level clears & star milestones.
  - `catcher` (*Sorting Depot*, `B01`–`B06`): Waste Catcher clears, 100 correct sorts, 100% run (5+ items), 5× combo, 10 clears, 20 clears (Trophy).
  - `maze` (*Living Maze*, `C01`–`C06`): Living Maze clears, 50 correct deliveries, 0-error run (2+ items), all 5 materials delivered, 10 clears, 20 clears (Trophy).
  - `quiz` (*Field Laboratory*, `D01`–`D06`): Eco Quiz clears, 50 correct outcomes, 100% accuracy clear, all 6 question types succeeded, 10 clears, 20 clears (Trophy).
  - `archive` (*Eco Archive*, `E01`–`E05`): 5/20/40 (Trophy) specimens discovered, 1/10 specimens mastered under existing Eco Archive policy (`>= 5` attempts, `>= 3` correct, `>= 80%` accuracy).
  - `mastery` (*Environmental Mastery*, `F01`–`F04`): `>= 10` recorded attempts and `>= 80%` accuracy per `WasteClassification` (`Biodegradable`, `Recyclable`, `Residual`, `Special Waste`).
  - `dedication` (*Dedication*, `G01`–`G02`): 10 and 50 distinct completed eligible sessions.
  - `legendary` (*Legendary Honors*, `H01`–`H03`): All 3 stations cleared (`H01`), 180 campaign stars (`H02`, Trophy), and `Outpost Legend` (`H03`, Trophy: 60/60 levels + 40/40 specimens + 4/4 classification masteries).
- **Rarity Tiers:** `common`, `rare`, `epic`, `legendary` (paired with distinct icons and labels, never color-only).

## 2. Evaluation, Historical Reconciliation & Data Integrity

- **Source of Truth:** `LobbyData` (authoritative campaign clears & stars), `ArchiveSnapshot` (discovery & mastery), and `LocalSortingProgress` `SortingReceipt` records.
- **Eligibility:** Deduplicated by `SortingReceipt.id`; `practice == true` and `tutorial == true` receipts are excluded. Missing item-level counts are never fabricated from score.
- **Preservation:** Once unlocked, an achievement is persisted in `envelope['achievementUnlocks']` and never revoked if later gameplay lowers current accuracy.
- **Initial Reconciliation:** When `achievementUnlocks` is empty and `achievementCatalogVersion == 0`, existing accomplishments are recognized with `recognizedFromHistory: true` and pre-acknowledged so existing players see a single calm summary rather than dozens of popups.

## 3. Rewards, Duplicate Prevention & Featured Honor

- **Reward Policy (Cosmetic / Recognition Only):** Rewards are `Explorer Title`, `Honor Seal`, or `Major Trophy`. Zero campaign XP or stars are added by achievement claims.
- **Idempotent Claiming:** `LocalSortingProgress.claimAchievementReward()` executes inside the serialized `_write` queue and checks `rewardId` uniqueness before appending to `envelope['rewardClaims']`. `LocalAchievementRepository` also guards concurrent in-flight claims.
- **Featured Honor:** `setFeaturedHonor(String? achievementId)` validates the achievement is unlocked before persisting `envelope['featuredHonorId']`.

## 4. Proposed Future Backend Endpoints

```http
GET   /api/v1/achievements
GET   /api/v1/me/achievements
GET   /api/v1/me/achievements/{achievementId}
GET   /api/v1/me/achievement-rewards
POST  /api/v1/me/achievement-rewards/{rewardId}/claim
PATCH /api/v1/me/featured-honor
```

- Future backend must authenticate the player, validate `sessionId` ownership and achievement eligibility server-side, enforce idempotent reward claims by `rewardId`, preserve catalog versions, and authorize public featured-honor visibility.

## 5. Phase 15A Recovery Notes

- **Route-Scoped Navigation Fix (`lib/achievements/hall_of_honors_flow.dart`):** `_continueForCategory()` pops the Hall of Honors stack cleanly to the root `LobbyScreen` route (`Navigator.of(context).popUntil((r) => r.isFirst)`) before invoking the destination callback (`EcoArchive` / `Guide` tab, `Games` tab, or campaign route), eliminating the black screen caused by an extra `.pop()`.
- **Artwork Path Corrections:** Verified `achievement_models.dart` uses `assets/art/stations/catcher.webp` and `assets/art/maze/living-maze.jpg`, and corrected `performance_analytics_screen.dart` to use those same bundled assets.
- **Regression Suite:** Expanded `test/achievements_test.dart` to bring the full `flutter test --no-pub` suite to **85/85 passing** tests.
