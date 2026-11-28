# Phase 14 — Player Record Integration & Backend Contract

This document defines the local data contracts, analytics rules, and proposed backend integration points for **Phase 14 — Player Record** in **EcoSort — Tideglass Outpost**.

## 1. Local Profile Identity & Persistence

- **Storage Envelope (`LocalSortingProgress`):**
  - Stored inside the existing version-1 serialized JSON envelope under `envelope['playerProfile']`:
    ```json
    {
      "displayName": "Mika Reyes",
      "avatarId": "mika"
    }
    ```
  - Methods: `readPlayerProfile()` and `savePlayerProfile({required String displayName, required String avatarId})`.
  - Preserves all existing `sessions`, `archiveBookmarks`, `archiveRecentViews`, and tutorial completion flags without altering XP, stars, or campaign unlocks.
- **Explorer Portraits (`explorerAvatars` / `avatarAssetForId`):**
  - 5 bundled HD explorer portraits:
    - `mika` (`assets/art/mika.webp`)
    - `kai` (`assets/art/profile/avatar_kai.jpg`)
    - `amara` (`assets/art/profile/avatar_amara.jpg`)
    - `mateo` (`assets/art/profile/avatar_mateo.jpg`)
    - `lin` (`assets/art/profile/avatar_lin.jpg`)
- **Propagation:**
  - `MockLobbyRepository.loadLobby()` reads `readPlayerProfile()` and populates `PlayerSummary.displayName` and `PlayerSummary.avatarId`.
  - `LobbyHud`, `LocalLeaderboardRepository`, and `ProfileHqScreen` all read `player.avatarAsset` and `player.displayName`, so edits in `EditProfileScreen` immediately update the Home HUD, Leaderboard summary, and Player Record HQ.

## 2. Analytics & History Integrity Rules (`ProfileAnalyticsService`)

- **Source of Truth:** Local `SortingReceipt` records (`lib/data/local_sorting_progress.dart`) combined with `LobbyData` and `ArchiveSnapshot`.
- **Deduplication & Practice Exclusion:** Receipts are deduplicated by `SortingReceipt.id`; practice/tutorial payloads (`practice == true` or `tutorial == true`) are excluded from official history and analytics.
- **Weighted Accuracy:** Computed across summed numerators and denominators (`correct / (correct + incorrect + missed)` for Catcher, `correct / (correct + incorrect)` for Maze/Quiz), returning `null` when the denominator is `0` (rendered as `—`).
- **Period Boundaries:** `PerformancePeriod` (`allTime`, `today`, `last7Days`, `last30Days`) uses **Asia/Manila (`UTC+08:00`)** calendar boundaries matching `RankingPeriodCalculator`.
- **Personal Records Eligibility:** Only `completed == true` official runs qualify (`computeRecords`), preventing failed high-score runs from claiming personal bests.
- **Learning Insights Confidence Gate:** Classification and material insights surface `< 5` recorded attempts as insufficient data rather than overclaiming strength/weakness.
- **Read-Only History:** `HistoryDetailScreen` renders a frozen snapshot of recorded outcomes and item/question evidence (with graceful fallback for older receipts lacking item-level arrays) and offers `Replay Mission` without mutating historical receipts.
- **Mode Comparison & Insights (`ProfileAnalyticsService`):** `computeModeComparisons()` and `computePerformanceInsights()` compare stations strictly on weighted accuracy and completion rate (never cross-mode raw score), surfacing strongest/practice stations and `< 2` session / `< 2` mode insufficient-data notes.

## 3. Proposed Future Backend Sync Contract

When connecting to a remote backend:
- **`GET /api/profile` & `PATCH /api/profile`:** Sync `displayName` (validated 2–24 characters) and `avatarId` (validated against server-known portrait IDs).
- **`GET /api/profile/history`:** Paginated list of authoritative `SortingReceipt`-equivalent session records keyed by `sessionId` (idempotent on submission).
- **`GET /api/profile/analytics`:** Server-computed aggregates matching the weighted-accuracy, Asia/Manila period, and completed-only personal-record rules above.
