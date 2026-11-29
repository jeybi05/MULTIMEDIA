# Players Management · Phase 02C / 02C.1 / 02C.2

## Phase 02C.1 artwork

Current checkout verification reported zero analyzer issues, 36 passing web widget tests, a successful Flutter Web debug build and a successful Wasm dry run. Chrome preview verified all three workspace routes, pose asset loading, browser Back and Forward, seven viewport widths from 390 to 1920 pixels, and the Choose a Player action. Backend behavior in widget tests uses mocks. Live administrator records were outside this verification.

The five transparent WebP assets in `assets/expedition/players/` were created with built-in ImageGen and optimized at 875 pixels wide. The mascot prompt set used the official Shelly art to preserve lime scales, cream cheeks, bronze blue-lens goggles, explorer vest and backpack. It requested four poses for the directory, records, accounts, and profile: a downward-pointing lean, a field tablet with stylus, a gold-trimmed emerald security shield, and a lean over a sandstone ledge. A separate prompt requested an emerald-chart clipboard with a brass magnifier, rock and tropical foliage for the records selector. The existing lagoon, trophy and station art are reused.

## Workspace routes

| Route | Implemented behavior |
|---|---|
| `/#/admin/players/all-players` | Player directory with account and recent-activity summary cards, local search for name/username/email/ID, status and registration filters, field sorting, six rows per page, refresh and authorized filtered CSV. The main table places identity and status first and moves long IDs to the profile and copy menu. |
| `/#/admin/players/player-records` | Search and select a player; load only that player's detail request. List known records with result and UTC date filters, game filter when multiple modes exist, paging, record details, and an authorized filtered CSV. For Supabase this is the latest 100 submitted pilot attempts per player. |
| `/#/admin/players/account-management` | Account state summary, verification indicators, registration, latest recorded activity and access to the Account profile group. Status is distinct from recent activity and online presence. |

The selected profile opens on the existing protected navigator, preserving the underlying roster filters and page. Row actions open the profile or records, and copy the selected ID or email. The five profile groups are Overview, Gameplay & Progress, Learning Performance, Rewards & Collection, and Activity & Account. Secondary chips appear within the relevant group. The gameplay view separates known campaign structure from unknown personal clears, XP and stars. Learning shows the real pilot result counts in a proportional, labeled breakdown with hover tooltips when there is more than one submission. A single response displays counts as text. Record details use the fields returned by the service.

The official lagoon, turtle and station art are reused. Summary cards align per row, the directory changes to compact rows below 780 logical pixels of content width, and record tables use compact rows below 660. Filters and profile tabs wrap. Shared surfaces, tab chips, status and notice styles remain in use. The Players-only banner and metric grid do not change the general Dashboard or Sidebar.

## Data, authorization and exports

- **Supabase.** Existing roster and profile RPCs supply account identity, status, registration, latest recorded activity, pilot submission count, latest 100 attempts and pilot correctness/accuracy. Recent activity means the latest recorded sign-in or submission falls in the last 30 UTC calendar days. Recent registrations use the same inclusive UTC calendar window. Summary counts are based on the loaded roster. Current online presence and separate sign-in history are unavailable. The derived verification chip marks active Supabase accounts verified and pending accounts pending; suspended rows can have unknown verification.
- **Runtime scope.** Unavailable synchronized values are labeled. The archive, progression, wallet, loadout, reward claims and achievement sections do not substitute zero or preview values for missing player data. Campaign art and 4 stages/20 levels/60 available stars per game describe the catalog only. The disconnected debug preview remains visibly labeled and uses its pre-existing session-local data. The optional HTTP service retains its pre-existing capability checks and documented correction flow.
- **Access.** Supabase remains read-only. The existing admin gate and grants are used. No account writes, migrations, auth policy edits or player data synchronization were added. Profile fields are projected to basic display values with credential-like keys omitted. Existing authorization and backend enforcement remain the protection boundary.
- **Exports.** CSV copies matching records across local pages to the clipboard. Roster export requires the existing export capability. Records export operates only on this selected player's returned records with the same permission. Missing values remain blank, formula-like prefixes are escaped, and success feedback appears after the clipboard operation. Live browser clipboard permissions are environment-specific.
- **Phase 03 dependencies.** Server-side roster filtering/pagination and a cross-player submissions query are not present in the current RPCs. The roster loads the authorized array once per refresh and filters it locally. Separate sign-in/verification details, complete campaign records, server-authoritative progression and rewards, and audited account operations remain integration work. Use the [sync contract](MOBILE_WEB_SYNC_CONTRACT.md) before implementing them.

## Files

- Players workspace, data model, profile and record browser in `lib/features/players/`.
- Part wiring in `lib/main.dart` and removal of the legacy Players instructions in `lib/shared/admin_workspaces.dart`.
- Regression cases in `test/widget_test.dart` and `test/admin_navigation_test.dart`.

## Verification

- `flutter analyze --no-pub` completed with zero issues.
- Eight targeted widget tests passed. They cover mocked Supabase authorization and reads, pilot record details and profile presentation, optional HTTP permission gates, roster sorting/search/pagination, recovery from a failed refresh, date-filtered formula-safe CSV, clipboard failure feedback, protected deep links, and approved Dashboard and Sidebar layout regressions.
- The responsive widget scenario exercised all three Players routes at 1920, 1440, 1366, 1280, 1024, 768 and 390 logical pixels and opened all profile groups on narrow layout.
- Documentation links and the scoped Git whitespace check passed. This phase verified the data paths with mock responses. Live administrator sign-in and production records remain manual review items. Verification used targeted tests and static analysis.

Open `/#/admin/players/all-players` after starting Flutter Web with the existing local Supabase configuration. See the [run command](README.md).
