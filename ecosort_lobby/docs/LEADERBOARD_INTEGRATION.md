# EcoSort — Outpost Records (Leaderboard) Integration Contract

This document defines the proposed contract between the **EcoSort Flutter Mobile App** (`lib/leaderboard/`) and the **Shared Backend / Web Administration System**.

## 1. Proposed Endpoint

```http
GET /api/leaderboard?mode=overall&period=weekly&page=1&limit=20
```

### Query Parameters

| Parameter | Allowed Values | Notes |
| --- | --- | --- |
| `mode` | `overall`, `waste_catcher`, `maze_waste_sorting`, `eco_quiz` | Matches `RankingMode.apiId`. |
| `period` | `daily`, `weekly`, `monthly`, `all_time` | Matches `RankingPeriod.apiId`. |
| `page` | `1..N` (default `1`) | 1-based page index. |
| `limit` | `1..50` (default `20`) | Page size. |

## 2. Proposed Response Payload

```json
{
  "mode": "overall",
  "period": "weekly",
  "timezone": "Asia/Manila",
  "period_start": "2026-11-23T00:00:00+08:00",
  "period_end": "2026-11-30T00:00:00+08:00",
  "generated_at": "2026-11-28T13:30:00+08:00",
  "ranking_policy_version": "1.0",
  "entries": [
    {
      "rank": 1,
      "public_player_id": "usr_1042",
      "display_name": "Mika Reyes",
      "avatar_url": "https://cdn.example/avatars/mika.webp",
      "total_score": 4820,
      "games_completed": 6,
      "accuracy": 91.5,
      "achievement_time": "2026-11-28T04:12:10Z"
    }
  ],
  "current_player": {
    "rank": 1,
    "public_player_id": "usr_1042",
    "display_name": "Mika Reyes",
    "total_score": 4820,
    "games_completed": 6,
    "accuracy": 91.5,
    "achievement_time": "2026-11-28T04:12:10Z"
  },
  "pagination": {
    "page": 1,
    "limit": 20,
    "has_more": false
  }
}
```

## 3. Authoritative Ranking Policy (`v1.0`)

- **Accuracy Unit:** Percentage `0.0` to `100.0` (nullable when applicable attempt denominator is `0`).
- **Session Eligibility:** Only validated `completed == true` sessions count. Tutorials, practice drills, failed runs, abandoned runs, and duplicate `sessionId` submissions are excluded.
- **Total Score:** Sum of eligible completed session scores in the selected mode and period. Legitimately completed replays count once per unique `sessionId` (campaign XP remains one-time per level).
- **Overall Mode Note:** Aggregates raw completed session scores across all three modes without undocumented multipliers. If future score-scale balancing is desired, update `ranking_policy_version`.
- **Tie-Breaking:**
  1. Higher `total_score`
  2. Higher aggregate `accuracy` (null treated as below any valid accuracy)
  3. Earlier `achievement_time` (UTC timestamp when the final included score was reached)
  4. Stable `public_player_id` ascending
- **Time Period Boundaries (`Asia/Manila`, UTC+08:00):**
  - `daily`: `[00:00:00, next day 00:00:00)`
  - `weekly`: `[Monday 00:00:00, next Monday 00:00:00)`
  - `monthly`: `[1st of month 00:00:00, 1st of next month 00:00:00)`
  - `all_time`: all eligible sessions

## 4. Backend Validation & Privacy Requirements

- Authenticate the player via bearer/session token; never trust client-supplied rank values or unverified client-only scores.
- Validate `sessionId` uniqueness, ownership, `mode`, and `completed` status before persisting.
- Expose only public competitor fields (`rank`, `public_player_id`, `display_name`, `avatar_url`, `total_score`, `games_completed`, `accuracy`, `achievement_time`); never expose email, tokens, device IDs, or private gameplay history.
- Distinguish `online`, `offlineCached` (with `lastSyncedAt`), `localOnly`, and `unavailable` states.
