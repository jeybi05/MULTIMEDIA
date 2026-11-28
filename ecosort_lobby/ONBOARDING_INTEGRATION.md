# Phase 17 field orientation

| Chapter | Player interaction |
| --- | --- |
| Welcome to EcoSort | Meet the expedition companion and discover the Sorting Depot. |
| Waste Catcher | Drag a banana peel or choose one of four stationary bins. |
| Living Maze | Trace or tap a short path and choose a destination from five existing materials. |
| Eco Quiz | Answer a separate true-or-false sample and get feedback. |
| Your Field Progress | Inspect the campaign, Eco Archive, and Player Record summaries. |
| Your EcoSort Adventure Begins | Review the active player card and enter Home. |

[ExpeditionOnboarding](lib/expedition/onboarding.dart) renders both first-run orientation and replay. First-run Next, Previous, Skip, and completion commit session metadata before navigating. Restart resumes the committed chapter. Skip can be cancelled before writing. A returning pre-Phase 17 profile bypasses its first-run tour and can replay it.

Account Management and Help & Support both launch a replay. Replay chapter and demonstration state are widget-local. Demos have no campaign callbacks and create no receipts, XP, stars, achievements, archive discoveries, mastery updates, or leaderboard entries. The tour reuses existing station artwork and current game categories, and offers a tap alternative for the two gesture demonstrations.

See the [session schema and migration](SESSION_MIGRATION.md) and [Phase 17 tests](test/expedition_test.dart).
