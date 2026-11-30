# Phase 18A — Existing Supabase integration verification

**Date:** 2026-11-30  
**Status:** Local verification complete. Hosted Supabase and Android device checks pending.

## Evidence

| Check | Result |
| --- | --- |
| Android app Flutter suite | 137 tests passed. Registration is covered with a mocked Supabase HTTP client. Archive tests cover merging educational content with bundled data. Campaign and other on-device flows have regression coverage. |
| Web admin Flutter suite | 29 tests passed. The Supabase widget test mocks the admin grant, Question Bank, player history, and Archive publication. |
| Static analysis | Both Flutter projects reported zero issues. |
| Live prerequisites | This checkout had neither ignored client config file, a linked Supabase project, nor an available Android device or emulator. The Chrome preview ran without a Supabase connection. |
| Scope | Source review and local Flutter tests. Hosted migrations, seed data, Auth, permissions, and cross-client flows were left pending. |

## Client configuration

Both clients accept `ECOSORT_SUPABASE_URL` and `ECOSORT_SUPABASE_PUBLISHABLE_KEY`. They need the same project URL and publishable key for a cross-client test.

- **Android (`ecosort_lobby`)** reads build defines or, in debug, `assets/branding/supabase.local.json`. It requires HTTPS and an `sb_publishable_` key. Without those settings, guest play is available and Supabase Auth and the pilot are unavailable.
- **Web (`flutter_application_1`)** reads build defines or, in localhost debug, `web/supabase.local.json`. Configured Admin Login signs in with Supabase Auth, then calls `ecosort_quiz_admin_bank` to check admin access. Web sessions use in-memory storage. An unconfigured build offers the local demo login.

## Migration and seed inventory

All six files under [supabase/migrations](../../supabase/migrations/) were reviewed. Hosted status for each is **unknown**.

| Version | Objects and behavior in the repository |
| --- | --- |
| `20261129000100` | Private `admins`, `quiz_questions`, and `quiz_attempts` tables. Admin bank and save RPCs, player start and submit RPCs. Attempt snapshots retain the question version and grading data. |
| `20261129000200` | Private roster view and submitted-attempt index. Admin roster and profile RPCs join Auth users to submitted attempts. Game History returns the latest 100 submissions per player. Performance aggregates all of that player's submitted attempts. |
| `20261129000300` | Submitted-attempt date index and admin Dashboard RPC. Returns Auth and pilot aggregates and recent activity for the requested period. |
| `20261129000400` | Private `archive_guidance` table, public guidance read RPC, and admin guidance publish RPC with revision checks. |
| `20261129000500` | Adds specimen content to guidance and creates private `archive_content` for classifications and articles. Public combined feed and admin publish RPC share revision checks with guidance. |
| `20261129000600` | Admin Archive analytics RPC. Discovery and mastery aggregate submitted specimen evidence. The visual pilot can contribute specimen evidence. The True or False connection question does not. |

[Seed SQL](../../supabase/seed.sql) defines 126 published quiz questions, including `claim-source` (True or False) and `visual-banana` (visual). It inserts missing question IDs and preserves edits on conflict. It creates no accounts, role grants, or Archive publications.

The SQL links administrators and quiz attempts to `auth.users` through user IDs and attempts to questions through the question ID. All five private tables enable RLS. The migrations define zero table policies, revoke client access to the private schema, and use public RPCs for client access. Admin RPCs check `auth.uid()` against `admins`. Public Archive feeds grant execution to both visitor and authenticated roles. Quiz start and submit grant execution to authenticated callers, and submit checks ownership, requires an unsubmitted attempt less than an hour old, and locks the row before grading. These controls were reviewed in source. Their deployed definitions and behavior remain open.

## Module data sources

| Area | Data path in the current code |
| --- | --- |
| Android account and Online Eco Quiz Pilot | Supabase Auth and the quiz RPCs when configured. The pilot UI has two supported choices, `claim-source` and `visual-banana`. |
| Android campaign, local account/expedition, progression, profile, economy/shop, inventory, achievements, settings | Bundled rules and on-device state. Catcher, Maze, and campaign Eco Quiz run locally. Leaderboard previews use local and bundled data. |
| Android Eco Archive | Supabase public content feed when configured, older guidance RPC for a missing combined RPC, then bundled educational content as fallback. Bookmarks and gameplay evidence use device-local data. |
| Web Dashboard | Supabase Auth and submitted-pilot metrics on the configured path, optional dashboard HTTP API, or an unconnected summary. |
| Web Player Management | Supabase roster and read-only pilot history and accuracy on the configured path. Optional players HTTP API for supported write actions. Demo roster and session-local edits in preview. |
| Web Eco Archive | Supabase specimen, classification, and article publication and feeds when configured, plus separate discovery/mastery analytics. The Archive combines published material with bundled specimen data. |
| Web Eco Quiz Management | Supabase Question Bank and save RPC when configured, optional quiz HTTP API, or bundled bank with preview edits. |
| Web Game Management, Level Management, Waste Library and Categories | Bundled exports and session-local preview changes, with optional games and waste HTTP APIs. These integrations are separate from the Supabase migrations. |
| Web Leaderboards, Reports and Analytics, System Configuration, Security and My Account | Sample or preview data and local UI state in the implemented screens. Logout uses the session flow. Archive analytics and the Dashboard have their own live paths. |
| Web Player Progression, Eco Shop, Economy Management, Collection Management, Daily Challenges, Hall of Honors, Announcements, Support Center | Planned workspace screens. |
| Web Website Management and Media Library | Public page previews and bundled media. Other workspace sections may show planned screens. |

## Gaps and dependencies

- Android account sign-in enters the existing device-local expedition through `resume` or `startGuest`. On the same device, this is separate from server-side player isolation. The account screen's sign-out calls the local expedition controller, while the pilot has a separate Supabase sign-out action. Check that switching from Player A to Player B clears the prior remote session and identify which device-local records each user can see before closing the separation criterion.
- Android registration and login need the hosted Auth settings and email confirmation flow verified with test addresses. Android password recovery, account linking, and cloud campaign sync are outside the current integration. The quiz pilot has its own choice UI and does not feed campaign progression.
- Web admin login depends on the foundation Question Bank RPC. Live Player Records depend on the roster migration. Archive specimen, classification, and article publication depend on migrations 00400 and 00500, and Archive analytics need 00600. Publication verification should use a clearly identified test entry in the development project.
- The [setup notes](../../supabase/README.md) describe applying some migrations in the SQL Editor. Compare the hosted migration ledger with actual tables, keys, RLS, grants, views, and RPC signatures before deciding whether any version is missing. A missing ledger entry by itself is insufficient evidence. [Supabase migration tracking](https://supabase.com/docs/guides/deployment/database-migrations)

## Implementation checklist

- [x] Review Android and web Supabase configuration and fallback behavior.
- [x] Inspect all six migrations, seed, tables, relationships, RPCs, authentication, grants, and RLS as defined in source.
- [x] Map data sources and document integration gaps and dependencies.
- [x] Run both Flutter regression suites and static analysis.
- [ ] Verify hosted migration history and actual schema, grants, RLS, functions, and seeded pilot question availability. Record the project and each migration's evidence.
- [ ] Verify Android registration, confirmation if required, and login with Player A. Log in separately as Player B and verify that the intended account is active after each switch.
- [ ] Verify the authorized test administrator can log in to the Web Admin. Confirm Player A, Player B, and a signed-out visitor are denied live admin access and publishing.
- [ ] Publish a test Eco Archive entry as the administrator. Reopen the Archive on Android, confirm the published text displays, and confirm it is visible in guest mode.
- [ ] Submit a supported online quiz answer from Android as Player A. Record the question ID, result, and submission time. If checking specimen analytics, use `visual-banana` as well.
- [ ] Open Web Admin → Player Management → Player A → Game History and Performance. Confirm the submitted answer is attributed to Player A, with no corresponding entry for Player B.
- [ ] Verify that each player can access only their own private records through the supported flows. Verify same-device account switching, pilot sign-out, and visitor access. Record server and device-local outcomes separately.
- [ ] Smoke-test guest startup, offline Archive and campaign, and Web Admin sign-out on the actual clients.

Capture the actor, result, and timestamp for each live check. Use one authorized administrator, two separate test players, and a signed-out visitor. Keep passwords, tokens, and other credentials out of the report.
