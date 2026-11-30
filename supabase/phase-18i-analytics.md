# Phase 18I admin analytics

Apply [the analytics migration](migrations/20261130000800_admin_analytics.sql) after Phase 18H. The existing Dashboard RPC returns the expanded data. Reports uses `ecosort_admin_report(dataset, filters, page_offset)` and `ecosort_admin_report_levels()`. Each RPC requires an authenticated, active administrator session. The private analytics views and source tables have no direct grants to application roles.

## Time, eligibility, and filters

Report dates are inclusive UTC calendar dates. SQL uses the half-open interval from the first day's midnight through the midnight after the last day. Campaign rounds use Supabase receipt time so late uploads land once, on the date they arrive. Pilot questions use submission time. Registrations, ledger entries, cosmetic acquisitions, and audit events use their own server timestamps. Daily challenge rates use the scheduled Manila board date. The UTC activity feed includes first threshold crossings that occur within its selected interval. Lifetime and current configuration metrics carry their own scopes.

Campaign sources include accepted, account-owned campaign sessions. Practice, tutorials, abandoned rounds, administrators, and anonymous accounts are excluded. A server-accepted failure still counts as an attempt. The unique player/session key prevents retries from counting twice. Competitive moderation controls official standings and personal ranking records. These reports measure accepted gameplay, including rounds that were later moderated for leaderboard purposes.

Game, stage, level, and result filters apply to campaign evidence. Online pilot quiz evidence has a date, player, and question version, so filtered campaign-only level, stage, and result views omit pilot answers. Category filters apply to the expected general waste bin in Catcher or material bin in Maze. Transaction types apply to ledger-derived views. Player search uses a case-insensitive username substring or an exact account ID. Rank distribution and Archive discovery/mastery are lifetime metrics with player filtering. Ownership counts use acquisition date and player filtering.

## Metric inventory

| Dashboard or report | Authoritative source and calculation |
| --- | --- |
| Total registered players | Count registered email accounts in Auth, including pending email confirmation and excluding anonymous and administrator accounts. |
| New players and registration trend | Count the same accounts by creation date. |
| Active players, daily and monthly active charts | Distinct players with an accepted campaign session, a graded online pilot answer, or an Auth latest sign-in inside the period. Daily and monthly buckets deduplicate across sources. Month buckets are clipped to the chosen date range. Auth stores the latest sign-in, so historical sign-ins without gameplay are partial. |
| Online Quiz Attempts and Accuracy | Count graded pilot submissions. Accuracy is the fraction correct. This pilot feed is separate from campaign attempts. |
| Total sessions, games over time, mode popularity, and participation | Count accepted campaign sessions by date or mode and distinct participants when shown. |
| Completed sessions, failures, and level completion | Count sessions by verified completion result. Dividing each result count by attempts gives the clear and failure percentages. Distinct player-level clears count one clear per player and level in the selected period. Lifetime campaign finishers count players who cleared every bundled campaign level. |
| Average accuracy and score | The accuracy metric is the unweighted mean of each eligible session's correct count divided by its validated accuracy denominator, rounded to one decimal. Sessions with no graded opportunities contribute no accuracy value. Game and level scores average the verified points only within that game or level, with configurations pooled for descriptive analytics. |
| Player performance and rank distribution | Filtered rounds report attempts, clears, distinct levels, mean and best accuracy, best stars, and awarded XP per player. The lifetime rank buckets mirror the mobile thresholds for levels 1, 3, 6, 9, 13, 17, and 21, using 500 verified XP per level. |
| Stars and XP | Game and level reports sum stars from accepted attempts, including repeat awards shown on results, and sum server-awarded XP from receipts. Campaign clears and lifetime rank use their own calculations above. |
| Frequently missed items and incorrect selections | Expand validated Catcher events and Maze deliveries from accepted receipts. Count incorrect deliveries and misses separately. Expected bins follow the pinned waste catalog release for that receipt or the bundled mapping. Incorrect selections are grouped by expected and chosen bin. |
| Quiz question performance | Group campaign outcomes and graded pilot answers separately by question and version. Report encounters, correct, incorrect, unanswered, and correct encounters divided by total encounters. |
| Archive discoveries and specimen mastery | Use the Archive's shared evidence view. One discovery is a player/specimen pair with an encounter. Mastery requires five graded attempts, three correct, and at least 80% accuracy. The same view supports the lifetime Dashboard metrics and specimen table. |
| Category coverage | Count current published waste catalog entries per official category. This inventory view supports category filtering. |
| EcoCoins issued, spent, rewards, purchases, and trends | Positive confirmed ledger values are issuance, including positive administrative adjustments. Confirmed rewards exclude adjustments. Spend is the absolute sum of confirmed purchase debits. Daily, bonus, and achievement rewards are classified by ledger type. Failed or pending operations produce no confirmed ledger row. |
| Popular cosmetics and ownership | Count purchases and sum spend by cosmetic. Count distinct ownership records acquired by cosmetic in the selected period, including nonpurchase grants and restorations. |
| Published levels, active game modes, active daily challenges | Count the bundled campaign levels, game modes enabled by current admin metadata with bundled defaults, and currently active persisted daily schedules. Campaign level drafts leave the released rules in effect. Daily schedules become observable when stored by the scheduling flow. |
| Challenge completion | Group contribution records by player, board day, and game. Star objectives count only improvements to the player's best contribution per level. The rate is completed participant boards divided by boards with contributed evidence. Activity uses the first confirmed threshold crossing. |
| Recent activity | The latest 20 rows per category from registrations, graded pilot submissions, completed sessions, cosmetic purchases, Honors unlocks, confirmed daily threshold crossings, dated campaign/waste publications, player account reviews, and ranking reviews. System warning telemetry and a full cross-module publication/audit feed are unavailable. |

## Exports and performance

Dashboard CSV contains summary metrics with its selected dates and generation timestamp. Reports CSV exports every matching row of the selected view using the applied filters and stable SQL ordering. The printable report includes the visible page, report title, range, filters, and timestamp. Report files omit email, legal name, authentication data, device information, and raw gameplay evidence. Player Performance includes the public username. Empty exports keep the title, filter metadata, and column headers.

Supabase performs grouping and counting. Dashboard activity is capped at 20 rows per category, and each report response returns at most 50 rows. Report trend plots use the same rows visible in the associated table. The migration adds receipt-time, player/receipt-time, ledger-time, and ownership-time indexes. Raw item and question evidence is expanded only in the applicable views. Broad lifetime queries still aggregate their qualifying rows. CSV pagination makes separate reads, so concurrent changes may appear across pages. Production-size query latency has yet to be measured.

The available evidence does not cover unsigned guest play, offline attempts that never reached Supabase, historical login events beyond Auth's latest sign-in, client-only learning interactions, or a backend system-warning feed. Averages with no eligible denominator display as unavailable and counts with no qualifying records return zero.

## Validation

The [database smoke test](tests/admin_analytics_smoke.mjs) applies every migration to an isolated PGlite database. Run it from the repository root with `node supabase/tests/admin_analytics_smoke.mjs` and `@electric-sql/pglite` available to Node. It submits valid Catcher, Maze, and Quiz evidence and verifies deduplication, exclusions, scoped metrics, item outcomes, confirmed purchases and claims, empty periods, and denied access. The Flutter widget suite checks that the CSV reuses the selected filter and reads all matching pages.

The migration still needs to be applied on `ecosort-dev`. Validate the hosted RPCs and browser print dialog there before treating the hosted rollout as complete.

