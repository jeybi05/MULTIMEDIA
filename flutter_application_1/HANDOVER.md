# EcoSort Web Admin handover

## Centered public hero and cinematic Admin Login

- [Public hero](lib/features/public_site/public_design.dart) now fills the desktop viewport under the light navigation bar. The original mascot is centered over a live italic ECO SORT wordmark. Download, Explore Games and Gameplay Preview sit at lower left. The waterfall and research facility blend into the right side. The interactive About, Games, Learning Guide, Leaderboard and Contact sections retain their responsive viewport layouts. The EcoSort information strip moves to the top of About, and Contact uses the wider lagoon artwork.
- [Admin Login](lib/features/auth/login_page.dart) and its [full-screen scene](lib/features/auth/login_scene.dart) use a bright landscape, left-center mascot, three-line invitation and right-aligned mint glass form. Tablet and mobile stack the artwork and form. The form preserves Supabase password authentication, the existing admin grant check and the return link. Remember me retains only the successful identifier in memory during the current app session. Connected password recovery is unavailable. The debug preview offers a clearly labeled helper for its existing sample credentials.
- [Router](lib/shared/admin_router.dart) carries the public motion setting into the login route. The login scene also honors system reduced motion. [main.dart](lib/main.dart) registers the scene part. Dashboard authorization, persistence options and mobile synchronization use their existing paths.
- [lagoon-panorama.webp](assets/expedition/public/lagoon-panorama.webp) is a 526 KiB ImageGen asset, prompted from the official lagoon as a wide 16:9 tropical environment with left-side waterfalls, turquoise water, glass research domes on the right and a foreground rock ledge. The generated layer contains scenery only. Flutter renders the logo, original mascot, framing, fields and buttons independently.

### Verification

- `flutter analyze --no-pub` reported no issues. All 39 tests passed, including loading, invalid credentials, admin grants, session-only Remember me, the public back action and motion preference retention. The release and debug web builds succeeded along with the Wasm dry runs. `flutter run --no-pub -d chrome --no-resident` launched successfully.
- Chrome checked the public hero and Admin Login at 1920, 1600, 1440, 1366, 1280, 1024, 768, 390 and 360 px. Checks included the centered mascot, lower-left actions, gameplay preview, section links, download dialog, desktop form fit, required fields, malformed email, password visibility and return to the public site. The configured origin loaded the protected Supabase sign-in screen. Sign-in, deep-link navigation and identifier-only restoration after sign-out were exercised using isolated Supabase responses.
- Public captures show [desktop](docs/cinematic-redesign/public-home-1600.png), [mobile](docs/cinematic-redesign/public-home-390.png) and the [Contact section](docs/cinematic-redesign/public-contact-1600.png). Login captures show [1920 × 1080](docs/cinematic-redesign/admin-login-1920.png), [1600 × 900](docs/cinematic-redesign/admin-login-1600.png), [1440 × 900](docs/cinematic-redesign/admin-login-1440.png), [1366 × 768](docs/cinematic-redesign/admin-login-1366.png) and [390 × 844](docs/cinematic-redesign/admin-login-390.png).

## Public website redesign

The public site now has six scroll-linked sections. The hero uses the approved explorer artwork at a larger scale, a clipped lagoon, an Outfit headline, and a white-to-mint palette. Its Download EcoSort and Explore Games actions remain on the hero. The header provides section navigation, the motion preference, and Admin Login. Desktop sections use the visible viewport as a minimum height. Tablet and phone sections stack and grow with their content.

- [public_home_page.dart](lib/features/public_site/public_home_page.dart) owns the shell, active section navigation, footer, APK dialog and Admin Login entry. [public_design.dart](lib/features/public_site/public_design.dart) contains the hero, shared public styles and responsive section frame. [turtle_mascot.dart](lib/features/public_site/turtle_mascot.dart) handles the reduced-motion-aware idle animation.
- [public_discover.dart](lib/features/public_site/public_discover.dart) contains the four interactive About topics, three game showcases and the artwork-based gameplay walkthrough. Game levels and stages come from the bundled campaign catalog. [about_page.dart](lib/features/public_site/about_page.dart) keeps the detailed About route and shares the new education components.
- [public_learn_records.dart](lib/features/public_site/public_learn_records.dart) pairs the four shared classifications with bundled specimen artwork and published classification guidance from the existing public `ecosort_archive_content` RPC. The guide keeps a bundled fallback. Public campaign standings and contact submissions have no deployed data feed in this repository. The previous sample standings remain explicitly labeled and omit retired games.
- [Public WebP assets](assets/expedition/public/) reuse the official standalone explorer, official logo and the Android records hall. The new guide reuses the bundled bin and specimen images and renders a slate interpretation of the Residual bin. No schema, authentication or mobile gameplay changes were required.
- [main.dart](lib/main.dart) registers the public parts, [pubspec.yaml](pubspec.yaml) registers the new artwork, and [widget_test.dart](test/widget_test.dart) covers the revised navigation, preview, motion controls, catalog details and published guidance.
- Production distribution uses an approved APK at `web/downloads/ecosort.apk` or the existing HTTPS `ECOSORT_ANDROID_DOWNLOAD_URL` build setting. The repo does not include a release APK.

### Verification

- `flutter analyze --no-pub` reported no issues. All 39 tests passed. The mobile navigation regression also passed after the final header adjustment. The release and debug web builds succeeded, including the Wasm dry-run check. `flutter run -d chrome --no-pub --no-resident` launched the site in Chrome.
- The final Chrome walkthrough checked 1920, 1600, 1440, 1366, 1280, 1024, 768, 390, and 360 px widths. It exercised section links and active navigation, the hero About arrow and Games action, topic selection, detailed About, game previews, classification details, the leaderboard filters, mobile navigation, motion control and Back to Top. The configured origin initialized Supabase, returned HTTP 200 from the public Eco Archive RPC, and opened the protected Admin Login. The walkthrough found no layout exceptions or missing image assets.
- Desktop screenshots at 1600 × 900 show the [hero](docs/public-redesign/01-home.png), [About](docs/public-redesign/02-about.png), [Games](docs/public-redesign/03-games.png), [Learning Guide](docs/public-redesign/04-learn.png), [Leaderboard](docs/public-redesign/05-leaderboard.png), and [Contact and footer](docs/public-redesign/06-contact.png).
- Mobile screenshots at 390 × 844 show the [hero](docs/public-redesign/mobile-home-390.png) and [Learning Guide](docs/public-redesign/mobile-learn-390.png).
- The Chrome download check used the existing locally built debug APK on an isolated test server with the preserved relative path. Deployment still requires the approved release artifact or the configured HTTPS download destination.

## Reports & Analytics redesign

Game Sessions now opens directly from the Reports & Analytics sidebar destination. Its actions open Economy Analytics and the preserved Player Analytics and Learning Analytics links. All four existing URLs still resolve. The pages use the full-width admin shell, departmental banners, dimensional metric cards, paired analytics panels and the existing responsive tables.

- **Campaign reporting.** The debug preview uses the existing clearly labeled sample sessions. Waste Match appears under historical demo rounds and has no active-game row. Connected campaign metrics are unavailable. All Time, Last 7 Days, Last 30 Days and a custom calendar range apply to the available sample sessions and CSV. Print opens the browser print command.
- **Catalog and item evidence.** Category proportions use the sum of published catalog records across the four supported classifications. The count identifies whether the configured catalog feed or bundled mobile catalog supplied it. Frequently Missed Items uses the existing administrator-only Eco Archive analytics procedure. The feed aggregates graded item-level evidence from the online quiz pilot and supports All Time. Review guidance opens the existing Waste Library specimen dialog. Preview does not inject item mistakes.
- **Economy.** Current wallet, purchase and reward events are device-local. The report shows unavailable states for metrics, charts, purchase rows and earning amounts. The Top Shop Items table reserves columns for the actual item, category, purchases and spend. Period application and export require a synchronized ledger. View Shop Items opens the existing Cosmetic Catalog. Campaign rewards, daily challenges and bonus, Hall of Honors claims, and historical migration reflect the mobile code.
- **Artwork.** Reports reuse the expedition lagoon and Players’ tablet-holding mascot. ImageGen used the official Shelly asset to create a welcoming pose holding a gold leaf EcoCoin beside an open chest, with the background removed. The optimized output is [economy.webp](assets/expedition/reports/economy.webp) at approximately 151 KiB.
- **Implementation.** Reports logic and presentation live in [reports_analytics.dart](lib/features/reports_analytics/reports_analytics.dart) and [report_presentation.dart](lib/features/reports_analytics/report_presentation.dart). Browser print has a conditional implementation. Changes also cover existing route dispatch, shared filter controls, the Players hero, the Archive RPC reader, the asset manifest, and reporting regressions in the existing widget suite.

Production campaign and economy data remain dependent on the synchronization contract and a verified reporting feed.

### Workspace and sidebar follow-through

Waste Library, Shop & Economy, Challenges & Achievements, Leaderboards, Content Management and System Settings reuse the Players-style cinematic heading and segmented controls. Each workspace has its own icon set and uses existing mascot artwork, with the new Economy artwork also appearing in Shop and the bundled Media Library. Waste catalog and Archive editors keep their existing data access. Leaderboards uses dimensional podium cards and a filtered empty state. System Settings uses layered form panels and identifies its configuration preview as session-local. Planned sections still show their data or publishing dependencies. The Shop's link to Economy Analytics and the reciprocal catalog link use the existing protected routes.

The sidebar uses the official logo, stacked on taller desktop layouts, with layered emerald selection, dividers between groups, existing lagoon and Shelly art, and a fixed account footer. The same ten routes, mobile drawer, focus controls and account actions remain in place.

These changes touch [admin_design.dart](lib/shared/admin_design.dart), [admin_workspaces.dart](lib/shared/admin_workspaces.dart), [admin_navigation.dart](lib/shared/admin_navigation.dart), [leaderboard.dart](lib/features/leaderboard/leaderboard.dart) and [game_configuration.dart](lib/features/game_configuration/game_configuration.dart).

### Final verification

- `flutter analyze --no-pub` reported no issues. All 38 tests passed with `flutter test --no-pub --reporter compact`. `flutter build web --debug --no-pub --no-web-resources-cdn` succeeded, including the Wasm dry run.
- Chrome exercised the two reports at 1920, 1440, 1280, 1024, 768 and 390 px. The checks covered all ten desktop destinations, the drawer and collapsed rail, browser Back and Forward, protected refresh, secondary report routes, the catalog shortcut, date application, clipboard CSV, the browser Print handler and sign-out. The six additional workspaces were inspected at desktop and mobile widths. Chrome reported no Flutter overflow, uncaught exception or failed image request during the walkthrough.
- An isolated Supabase test verified the protected online quiz specimen evidence and the existing disposal guidance dialog. Production accounts and data were outside the test. The Chrome screenshots use the labeled local preview.
- Desktop captures show [Game Sessions](docs/reports-redesign/game-sessions-1920.png) and [Economy Analytics](docs/reports-redesign/economy-analytics-1440.png). Mobile captures show [Game Sessions at 390 px](docs/reports-redesign/game-sessions-390.png) and [Economy Analytics at 390 px](docs/reports-redesign/economy-analytics-390.png).

## Global UI consistency and workspace width

The protected shell fills the width remaining beside the 248 px or 72 px rail, with responsive 22/16/12 px gutters. The sidebar, drawer, routes and sign-out continue to use the existing shell. The Players palette feeds shared primary buttons, tabs, panels and table headings. Existing page-specific art and game colors are retained.

- Dashboard and Players inherit the shared shell and spacing. Game Management keeps its per-game editors, level and stage views, Question Bank and game overview within the same wide workspace.
- Waste Library uses aligned category cards with consistent footer placement and a full-width classification table. Eco Archive uses a responsive specimen grid for both published content and the legacy guidance feed, preserving preview and edit actions.
- Leaderboard and report tables use the panel width with flexible columns and internal scrolling below their readable minimum widths. Each has a single Export control in its own heading. Report metric cards, Security forms and Media Library cards use shared equal-height rows.
- Shop & Economy, Challenges & Achievements, Content Management and System Settings keep their current data boundaries. Planned pages use shared headings and status treatment with an explanation of the required data or publishing source.

Implementation spans the shared Admin shell and design primitives, player profile gutters, feature tables, Waste Library and Archive, Leaderboards, Reports and Security. The geometry regression test checks the full workspace bounds on a 2400 px viewport across all ten destinations and both desktop rail widths. No schema, API or Android changes were made for this work.

### Workspaces and routes

The [route registry](lib/shared/admin_navigation.dart) remains authoritative for primary tabs, contextual sections and legacy URL aliases. The pages included in this review are:

| Workspace | Tabs, contextual pages and existing detail views |
|---|---|
| Dashboard | Unified summary, game stations, charts, activity and actions |
| Players | All Players, Player Records, Account Management, player profile and record details |
| Game Management | Waste Catcher, Maze Waste Sorting, Eco Quiz, Game Settings Overview, Stages & Levels (Levels, Stages, Unlock Requirements), Question Bank (Overview, Topics, Level Assignments) |
| Waste Library | Waste Items, Categories & Materials, Eco Archive (Specimen Library, Classification Guide, Quick Reference, Learning Articles, Discovery Analytics, Mastery Analytics) |
| Shop & Economy | Cosmetic Catalog (Overview, Categories, Featured Items), EcoCoins (Overview, Reward Rules), Transactions, Collections (Ownership, Equipment, Entitlements), XP & Ranks (XP Rules, Player Levels, Ranks, Stars) |
| Challenges & Achievements | Daily Challenges (Templates, Scheduling, Active Challenges, History), Hall of Honors (Achievements, Categories), Reward Claims |
| Leaderboards | Overall (Rankings, Session Validation, Moderation), Waste Catcher, Maze Waste Sorting, Eco Quiz |
| Reports & Analytics | Game Sessions, Player Analytics, Learning Analytics, Economy Analytics |
| Content Management | Website (Home, About, Games, FAQ, Downloads), Mobile Home, Announcements (In-App Notices, Scheduled Announcements), Media Library (All Media, Images, Artwork, Icons, Game Assets) |
| System Settings | General (Global Settings, Maintenance), Support (Inquiries, Bug Reports, Support Tickets), App Versions, Security (Admin Accounts, Permissions), Audit Logs |

### Verification and Chrome evidence

- `flutter analyze --no-pub` reported no issues. All 37 widget tests passed, with a further targeted pass for workspace geometry, the category shortcut and report exports. `flutter build web --debug --no-pub --no-web-resources-cdn` succeeded, including the Wasm dry run.
- The Chrome preview walkthrough opened the ten destinations and 74 canonical routes. The responsive pass used 1920×1080, 1600×900, 1440×900, 1366×768, 1280×720, 1024×768, 768×900, 390×844 and 2400×1000. It exercised desktop rail collapse, the mobile drawer, protected entry, browser history and sign-out.
- `flutter run --no-pub -d chrome --no-resident` also started and attached to a Chrome debug session. The walkthrough separately opened and canceled the game edit dialog and followed the Waste Category link to filtered items.
- The captures show the [Dashboard](docs/global-admin-ui/dashboard.png), [Players](docs/global-admin-ui/players.png), [Game Management](docs/global-admin-ui/game-management.png), [Waste Library](docs/global-admin-ui/waste-library.png), [Shop & Economy](docs/global-admin-ui/shop-economy.png), [Challenges & Achievements](docs/global-admin-ui/challenges-achievements.png), [Leaderboards](docs/global-admin-ui/leaderboards.png), [Reports](docs/global-admin-ui/reports-analytics.png), [Content Management](docs/global-admin-ui/content-management.png) and [System Settings](docs/global-admin-ui/system-settings.png). Additional views show [four aligned category cards](docs/global-admin-ui/categories-materials.png), [the Archive grid](docs/global-admin-ui/specimen-library.png), [the wide workspace](docs/global-admin-ui/players-wide.png) and [mobile Players](docs/global-admin-ui/players-mobile.png).
- Connected workflows were exercised with test responses in the existing widget suite. Chrome used the local preview. Production account operations and publishing were outside this verification.

## Phase 02D · Game Management Premium Redesign & Mobile Alignment

Completed a full visual and functional redesign of the Game Management module across all six primary destinations (`Waste Catcher`, `Maze Waste Sorting`, `Eco Quiz`, `Stages & Levels`, `Question Bank`, and `Game settings overview`) using the Players module design language and official mobile assets.

- **Full-width desktop layout & navigation.** Removed the `_adminGameWidth` (1240 px) cap in `lib/main.dart`, `lib/shared/admin_design.dart`, and `_ManagedGameLayout` so all Game Management pages expand to the shared `_adminMaxWidth` (1600 px) with 28 px desktop padding. Upgraded the primary tab bar in `lib/shared/admin_workspaces.dart` to use `_PlayersSegment` inside `_PlayerPanelSurface` with icons and emerald active states, plus a subordinate secondary section bar for `Stages & Levels` and `Question Bank`.
- **Shared presentation & equal-height grids.** Added `lib/features/game_modes/game_presentation.dart` with `_GameThemeSpec` (unique amber/coastal, emerald/botanical, and violet/gold research identities), `_GameCinematicHero`, `_GameEqualGrid` (with `_GameEqualGridScope`, `_GameCardBody`, and `_GameCardSpacer` for equal-height desktop/tablet rows and safe mobile stacking), `_GameKpiCard`, `_GameSourceBadge`, and `_GameUnavailableCard`.
- **Waste Catcher, Maze Waste Sorting & Eco Quiz.** Reused official mobile assets (`bin_green.png`, `bin_blue.png`, `bin_amber.png`, `bin_red.png`, `quiz-lab.jpg`, `campaign-depot.webp`, `mascot-coastal.png`, `mascot-forest.png`, `mascot-scientist.png`, `mascot-ocean-guardian.png`). Added the 4-bin Waste Catcher classification showcase, isolated drag-and-drop `_CatcherSandboxPreview` (four stationary bins), 5-material Maze destination showcase, deterministic `_AdminMazePreviewWidget` ported from `ecosort_lobby/lib/maze`, 6 Eco Quiz format cards with Question Bank filter handoff, visual slot-order badges, and inspectable level specimen/question pools.
- **Campaign Management & Question Bank.** Redesigned `lib/features/level_management/level_management.dart` with a campaign hero, 3 equal-height game summary cards, stage/difficulty filters and Table/Grid toggle in `_CampaignLevelList`, game-grouped stage cards in `Stages`, and visual progression paths in `Unlock Requirements`. Redesigned `lib/features/quiz_management/quiz_management.dart` with a Question Bank hero, KPI cards, format/topic badges, 7 topic cards with catalog distribution bars and empty-state Frequently Missed Questions, and stage-grouped `Level Assignments`.
- **Game Settings Overview & branding.** Transformed Game Settings Overview into a centralized control center with system KPIs, 3 equal-height game cards, a configuration comparison table, 8 functional quick-action shortcuts, and honest sync status panels. Replaced outdated `"Tideglass"` wording in `lib/features/quiz_management/bundled_quiz_bank.dart` user-facing prompts/explanations with `"EcoSort"` while keeping stable IDs intact.
- **Verification.** `flutter analyze --no-pub` reported no issues, all **36 tests** in `flutter test --no-pub --reporter compact` passed (including new responsive Game Management tests across 1440×900 and 390×844), and `flutter build web --debug --no-pub --no-web-resources-cdn` succeeded.
- **Remaining limitations.** Bundled mobile catalog definitions (`60` levels, `12` stages, `40` specimens, `126` quiz questions) and session-local edits remain local to the console unless a remote game/quiz HTTP endpoint is configured; live player gameplay telemetry, completion rates, and missed-question analytics remain truthfully marked unavailable pending backend synchronization.

## Phase 02C.2 · Player Profile Refinement & Global Players Alignment

Refined the individual Player Profile workspace, Rewards & Collection subsections, and side-by-side panel alignment across the Players module.

- **Shared equal-height panel system.** Updated `_PlayerPanels` and `_PlayerAnalyticsPanel` in `lib/features/players/player_presentation.dart` using `_PlayerRowScope` and `Stack` + `Positioned.fill` surface framing so side-by-side desktop cards align top and bottom edges without breaking inner `LayoutBuilder` charts/grids, while stacking naturally on narrow screens.
- **All Players, Account Management & Player Records alignment.** Enlarged and refined `_PlayerStatusChart` (136 px ring, centered total/focused readout, interactive legend), upgraded `Online quiz results` with an accuracy progress bar, and aligned `Select a player` with `Online Eco Quiz pilot` in `lib/features/players/player_records.dart`.
- **Full-width Player Profile & refined header/navigation.** Removed the 1160 px `ConstrainedBox` width cap in `lib/features/players/player_profile.dart` so the profile uses responsive desktop padding (28 px at >= 1100 px), refined the `_PlayerCinematicHero` header hierarchy and action pills, and separated primary group tabs from secondary sub-tabs.
- **Balanced Overview & dedicated Rewards & Collection.** Reorganized Overview with a full-width horizontal `_progressionCard`, 4-column equal-height `_PlayerMetricGrid`, equal-height Campaign Overview / Game Progress row, and Recent Activity / Pilot Submission Trend row. Removed duplicated wallet/collection summary panels above Rewards & Collection and built dedicated views for EcoCoins Wallet (single authoritative summary + filterable transaction history), Collection (8-category artwork gallery), Equipment (8-slot read-only loadout), Achievements (Hall of Honors 38-achievement catalog preview with category filters), and Daily Challenges (Asia/Manila day + 3-station rotation), plus Eco Archive and split Activity & Account panels.
- **Verification.** `flutter analyze --no-pub` reported no issues, all **35 tests** in `flutter test --no-pub --reporter compact` passed, and `flutter build web --debug --no-pub --no-web-resources-cdn` succeeded.
- **Remaining limitations.** Read-only Supabase RPCs still supply account identity, status, registration, latest recorded activity, and up to 100 online Eco Quiz pilot submissions per player; device-local mobile campaign clears, XP, stars, EcoCoins, collections, equipment, achievements, and daily challenges remain truthfully marked unavailable unless synchronized.

## Phase 02C.1 · Players Premium Redesign

Recovered and completed the Players module redesign across All Players, Player Records, Account Management, and the Individual Player Profile.

- **Visual direction & assets.** Reused the EcoSort lagoon backdrop (`assets/expedition/lagoon.jpg`), trophy metric artwork (`assets/expedition/metrics/trophy.png`), game station cards (`catcher.jpg`, `maze.jpg`, `quiz.jpg`), and newly generated 3D mascot/scene artwork under `assets/expedition/players/` (`directory.webp`, `records.webp`, `accounts.webp`, `profile.webp`, `clipboard.webp`) inside `_PlayerCinematicHero`, `_PlayerRecordsEmpty`, and dimensional `_PlayerMetricGrid` cards.
- **Workspaces & analytics.** All Players and Account Management present dimensional KPI cards, interactive `_PlayerRosterAnalytics` (7/30-day trend plot, `_PlayerStatusChart` ring chart with hover/tap legend, and Online quiz results summary), search/status/registration filters, responsive desktop table / mobile card views, pagination, and authorized CSV export. Player Records presents the autocomplete player picker, empty-state lagoon illustration, and `_PlayerRecordList` with result/game/UTC date-range filters, record details dialog, and CSV export.
- **Individual Player Profile.** Completed all five profile groups (`Overview`, `Gameplay & Progress`, `Learning Performance`, `Rewards & Collection`, `Activity & Account`) with all existing subsections, progression card, 3-game campaign catalog cards, pilot submission breakdown and trend charts, EcoCoins wallet and 8 cosmetic collection category previews, account/pilot timeline, and capability-gated administrative actions.
- **Fixes & verification.** Resolved the `unused_element_parameter` analyzer warning on `_PlayerPanelSurface`, fixed the `_PlayerStatusChart` legend `Row` overflow on narrow analytics columns, removed unreachable dead overview branch code in `player_profile.dart`, and updated off-screen tap scrolling in `test/widget_test.dart`. `flutter analyze --no-pub` reported no issues and all **35 tests** in `flutter test --no-pub` passed.
- **Remaining limitations.** Read-only Supabase RPCs continue to supply account identity, status, registration, latest recorded activity, and up to 100 online Eco Quiz pilot submissions per player; device-local mobile campaign clears, XP, stars, EcoCoins, collections, equipment, achievements, and daily challenges remain truthfully marked unavailable unless synchronized. Live administrator sign-in and manual Chrome visual inspection remain user-verified items.

## Phase 02C · Players Management

All Players, Player Records and Account Management now have distinct workspaces. The protected player profile groups overview, gameplay, learning, rewards and account data. Supabase continues to serve its existing read-only account and online quiz data. Mobile-only data has explicit unavailable states. See the [Players implementation](PLAYERS_MANAGEMENT_IMPLEMENTATION.md) for routes, exports, design decisions and remaining synchronization dependencies.

Review Phase 02C before authorizing 02D, Game Management UI. Use the [module specification](WEB_ADMIN_MODULE_SPECIFICATION.md) for the existing Catcher, Maze and Quiz contracts.

Phase 02C verification reported a clean analyzer and eight passing targeted tests, including all three Players routes at seven viewport widths. Supabase data verification used mocked responses.

## Phase 02B · Mobile alignment and administration requirements

Completed a documentation-only audit of the active Android player app (`ecosort_lobby`), public website and Web Admin (`flutter_application_1`), and six Supabase migrations. The approved Dashboard, Sidebar and ten destinations were preserved. Existing game rules, player records, code, backend configuration and assets were outside the edit scope.

- [Mobile feature alignment](MOBILE_FEATURE_ALIGNMENT.md) maps the active entry points and models to Admin workspaces. It records 60 campaign levels, 12 stages, 180 available stars, 40 waste specimens, 126 bundled quiz questions, 38 achievements and eight active cosmetic categories.
- [Module specification](WEB_ADMIN_MODULE_SPECIFICATION.md) defines requirements and data boundaries for the ten destinations and public website.
- [Synchronization contract](MOBILE_WEB_SYNC_CONTRACT.md) documents current reads/writes, proposed ownership, effective timing, offline behavior, historical snapshots and safe local migration.
- [Backend gap analysis](BACKEND_INTEGRATION_GAP_ANALYSIS.md) inventories migrations, evidence level, current RPC wiring and verification dependencies.

Supabase paths exist for Auth, the two-question online pilot, roster and pilot details, Dashboard summaries, and Eco Archive education and pilot analytics. Campaign, profile display identity, progression, economy, collections, challenges, honors and personal competitive records are still device-local. The current roster derives read-only account status; it does not provide live moderation or campaign history. Existing sample and optional HTTP features need clear provenance. No change to Admin/Player roles is proposed.

Validation for this phase used targeted source, schema and test-coverage inspection, source-derived catalog counts and documentation link/diff checks. Live Auth accounts, effective deployment and real publication remain staging verification items. Phase 02C is the recommended next approval item. Extend the existing Players roster and read-only detail using the current Auth/pilot fields and truthful unavailable states for device-only data. Leave account moderation and migration to the authorized backend work. See the [updated roadmap](WEB_ADMIN_ROADMAP.md).

## Phase 02A.1 · Dashboard composition and navigation

The Phase 02A Dashboard had unequal Analytics and Quick Actions panel edges, low-contrast action hierarchy, and a full-width activity filter that dominated sparse feeds. The navigation rail placed all destinations in one continuous list. The refinement gives the workspace a mostly neutral canvas, forest-green navigation, and small emerald, lime, and station-color accents.

- **Sidebar.** The ten existing links sit in four static groups in their original order. Overview holds Dashboard and Players. Game & learning holds Game Management and Waste Library. Rewards & engagement holds Shop & Economy, Challenges & Achievements, and Leaderboards. Insights & administration holds Reports & Analytics, Content Management, and System Settings. Navigation scrolls independently of the account footer. Expanded desktop rails show the official explorer over a masked lagoon above the footer at heights of at least 810 px. Short rails, collapsed rails and mobile drawers prioritize navigation and account controls.
- **Dashboard.** The official mascot is grounded into the hero with a soft shadow. Analytics and Quick Actions share top and bottom edges once the content reaches 880 px. Narrower layouts stack the panels. Shared surfaces frame both panels while their contents size independently, using ordinary layout rather than intrinsic chart measurement. Quick Action cards use dimensional category icons, keyboard focus and pointer states, and brief labels. Planned cards lead to their existing workspaces. Generate Report retains clipboard CSV export when a summary is available.
- **Analytics and activity.** Compact selectors sit beside their headings when space allows. The chart presents a small selected-value readout, subdued grid, and a nearby tooltip. Count series with zero to four events use whole-number ticks while percentages retain percentage units. The original adapters, UTC range and activity timestamps remain in place. Only the supported Supabase datasets supply registrations and submitted online quiz buckets. Recent Activity stays compact for an empty or short feed.
- **Preservation and scope.** The official logo, lagoon, turtle and station artwork are reused from the web asset bundle. This phase adds no runtime artwork or packages. Preview login, protected routes, existing editor callbacks, date selection and exports keep their previous behavior. Android and Supabase source and configuration were outside the edit scope. Live administrator sign-in and production writes remain unverified.
- **Files.** Code changes are in `lib/shared/admin_navigation.dart`, `lib/features/dashboard/dashboard_ui.dart` and `lib/features/dashboard/dashboard_chart.dart`. The new layout regression case is in `test/admin_navigation_test.dart`. The handover, [design system](WEB_DESIGN_SYSTEM.md), [roadmap](WEB_ADMIN_ROADMAP.md) and `docs/phase02a1/` record this phase.

### Phase 02A.1 verification

- `flutter analyze --no-pub` reported no issues. `flutter test --no-pub --reporter expanded` passed all **33 tests**. The added case covers group labels, matching desktop panel edges, the mascot's relationship to the account footer, short and collapsed rails, and panel stacking on mobile.
- `flutter build web --debug --no-pub --no-web-resources-cdn` succeeded, including the Wasm dry run.
- Chrome rendered **1920×1080, 1600×900, 1440×900, 1366×768, 1280×720, 1024×768, 768×900, and 390×844**. The run exercised rail collapse, mobile drawer, browser Back and Forward, legacy Dashboard URLs, protected refresh, preview logout, hover and tap selection, chart metric changes, and the Today date filter. It recorded no Flutter overflow errors, browser exceptions, or failed asset loads during those checks.
- In Chrome, Configure Level reached the existing Stages & Levels workspace and the planned Add Shop Item tile opened the Cosmetic Catalog. Widget coverage also exercised the Add Waste Item dialog and quiz editor.
- Chrome opened the configured Supabase sign-in gate. Captures named `fixture-*` use an isolated local test response with one registration and exercise missing and zero data. They contain no production records. The checkpoint comparison found only the four listed web code and test files changed. All ten pre-existing generated registrants retained their original file hashes.

### Phase 02A.1 Chrome evidence

| View | Captures |
|---|---|
| Dashboard and sidebar | [Full Dashboard](docs/phase02a1/dashboard-full.png), [1920×1080 overview](docs/phase02a1/dashboard-1920.png), [Sidebar hover](docs/phase02a1/sidebar-hover.png), [Collapsed rail](docs/phase02a1/collapsed-sidebar.png) |
| Analytics and operations | [Aligned panels and action cards](docs/phase02a1/fixture-aligned-panels.png), [Interactive tooltip](docs/phase02a1/fixture-chart-tooltip.png), [Selected zero day](docs/phase02a1/fixture-chart-zero-day.png), [Recent Activity](docs/phase02a1/fixture-recent-activity.png) |
| Laptop and desktop | [1600](docs/phase02a1/dashboard-1600.png), [1440](docs/phase02a1/dashboard-1440.png), [1366](docs/phase02a1/dashboard-1366.png), [1280](docs/phase02a1/dashboard-1280.png), [1024](docs/phase02a1/dashboard-1024.png) |
| Tablet and mobile | [768](docs/phase02a1/dashboard-768.png), [390](docs/phase02a1/dashboard-390.png), [Mobile drawer](docs/phase02a1/mobile-drawer-390.png), [Mobile chart](docs/phase02a1/fixture-mobile-chart.png) |

## Phase 02A · Unified Dashboard and analytics

The previous Dashboard repeated its sections in four tabs, squeezed station artwork into shallow strips, and rendered every metric as a narrow bar. The new page presents date and refresh controls, a compact Tideglass Outpost hero, primary KPIs, full-ratio station cards, analytics, quick actions, recent activity and supporting metrics in one scroll. The desktop header leaves the Dashboard title to the page heading. Compact screens keep it in the top bar. The sidebar keeps its ten primary destinations.

The canonical URL is `/#/admin/dashboard`. The former `system-overview`, `recent-activities`, `game-overview`, and `quick-actions` paths converge on the unified Dashboard. Game Management now owns the existing Game Settings Overview. The Dashboard station heading links to it, and the three cards open their existing game editors directly. Other workspaces keep their previous tabs, routes and actions.

KPI panels use softly elevated neutral surfaces, tinted borders, dimensional icon tiles and tabular values. Distinct labels represent unavailable data, loading and request failures. Station cards use the approved Waste Catcher, Living Maze and Eco Quiz artwork at 2:1, preserve amber, emerald and violet, and show bundled stage and level counts. Catalog availability appears where the default or session-local configuration supplies it. Quick Actions retain the editor and export callbacks and keep planned actions labeled. Recent Activity presents event-specific icons, timestamps and the original category filter.

The chart painter uses scaled axes and gridlines for trends and comparisons. It supports line/area traces for time series, columns for categorical metrics and economy comparisons, and a ring with a selectable legend for reported game-mode distribution. Numeric time-series and bar targets support hover, tap, focus and selection. The current readout is visible above the plot. Isolated snapshots without a daily series show a compact observation instead of a lone bar. The Supabase registrations and submitted-quiz datasets supply UTC daily count buckets. For these two series only, omitted days in valid ranges of up to 366 days become zero because the RPC counts actual events for the full requested period. Empty response arrays and absent datasets remain distinguishable. Custom endpoints and unsupported metrics never gain synthetic observations.

No chart package was added. The page reuses the original dashboard request, date filtering, refresh, CSV export, Auth gate, and official artwork. Three web-bundled images originally from Android's home assets add about 275 KiB before packaging. Axis geometry is painted in one canvas, and longer series use an internal horizontal scroll. Live activity trends beyond the existing latest-sign-in definition, official session distribution, accuracy comparisons, economy and learning reports still require their authoritative backend datasets.

### Phase 02A file inventory

- Dashboard composition and painting in `lib/features/dashboard/dashboard_ui.dart` and the new `dashboard_chart.dart`.
- Canonical routes and tab visibility in `lib/main.dart`, `lib/shared/admin_navigation.dart`, and `lib/shared/admin_workspaces.dart`.
- Shared surfaces and roster elevation in `lib/shared/admin_design.dart` and `lib/features/players/player_widgets.dart`.
- Asset declaration in `pubspec.yaml` and reused compass, calendar and trophy under `assets/expedition/metrics/`.
- Regression coverage in `test/admin_navigation_test.dart` and `test/widget_test.dart`. Documentation and screenshots are in this handover, the [design system](WEB_DESIGN_SYSTEM.md), the [roadmap](WEB_ADMIN_ROADMAP.md), and `docs/phase02a/`.

### Phase 02A verification

- `flutter analyze --no-pub` reported no issues, all **32 widget tests** passed, and the Flutter Web debug build succeeded. Tests cover the four former routes, laptop KPIs, station routing, missing and zero data, single and multiple observations, date changes, chart selection, account gating and existing actions.
- Chrome exercised the page at **1920×1080, 1600×900, 1440×900, 1366×768, 1280×720, 1024×768, 768×900, and 390×844**. The run verified route compatibility, Back and Forward, protected refresh, sign-out in preview, the small-screen drawer, chart hover and tap, and the activity feed. No page overflow, Flutter exceptions, or failed image and font requests were detected on those paths.
- Chrome initialized the configured Supabase client and showed the production-path login gate. Chart screenshots with values use an isolated local test fixture with one registration. No live account or production dataset was used for those captures. Real administrator sign-in and live writes were not exercised.
- The ten pre-existing generated registrants were preserved byte for byte. Android and Supabase source content was unchanged. Phase 03 remains for a separate review.

### Phase 02A Chrome evidence

| View | Screenshots |
|---|---|
| Overview and game artwork | [Desktop](docs/phase02a/dashboard-1920.png), [Game Management](docs/phase02a/game-management.png), [Connected layout with a single test record](docs/phase02a/fixture-dashboard-with-record.png) |
| Analytics and operations | [Hover tooltip and Quick Actions](docs/phase02a/fixture-chart-tooltip.png), [Selected zero day](docs/phase02a/fixture-chart-zero-day.png), [Recent Activity](docs/phase02a/fixture-recent-activity.png) |
| Responsive | [Laptop](docs/phase02a/dashboard-1366.png), [Tablet](docs/phase02a/dashboard-768.png), [Mobile](docs/phase02a/dashboard-390.png), [Mobile drawer](docs/phase02a/mobile-drawer-390.png), [Mobile chart](docs/phase02a/fixture-mobile-chart.png) |

## Phase 02 design system

The redesigned console uses the existing EcoSort lagoon, official mascot and game artwork, with Outfit from the Android app, a dark forest rail and neutral management surfaces. The light header, segmented tabs, panel hierarchy and status components cover all ten workspaces. The dashboard puts date controls and primary metrics above the charts, uses catalog-backed game station cards, and labels planned actions and unavailable records. The sign-in panel uses the same approved scene and mascot.

Auth, route aliases, report and editor behavior, Supabase queries, and Android definitions are carried through Phase 02. The existing Phase 01 work was checkpointed outside the repository before these edits. See [phase design details](WEB_DESIGN_SYSTEM.md) for tokens, component inventory, artwork sources, accessibility checks and limitations.

### Phase 02 file inventory

- Shell, routing theme and navigation in `lib/main.dart`, `lib/shared/admin_design.dart`, `lib/shared/admin_navigation.dart`, `lib/shared/admin_router.dart`, and `lib/shared/admin_workspaces.dart`.
- Dashboard composition and successful fetch timestamps in `lib/features/dashboard/dashboard_ui.dart` and `lib/features/dashboard/dashboard_data.dart`.
- Sign-in, game accents and layout, statuses, tables and filters in `lib/features/auth/login_page.dart`, `lib/features/game_modes/game_mode_data.dart`, `lib/features/game_modes/game_mode_widgets.dart`, `lib/features/players/player_widgets.dart`, `lib/features/shared/feature_table_widgets.dart`, and `lib/features/waste_items/waste_items.dart`.
- Outfit and its license in `assets/fonts/` and the web asset declarations in `pubspec.yaml`.
- Layout coverage in `test/admin_navigation_test.dart` and updated dashboard interaction coverage in `test/widget_test.dart`.
- [Design system](WEB_DESIGN_SYSTEM.md), [roadmap](WEB_ADMIN_ROADMAP.md), [README](README.md), this handover and rendered Chrome captures in `docs/phase02/`.

### Phase 02 verification

- `flutter analyze --no-pub` passed with no issues.
- `flutter test --no-pub --reporter expanded` passed **32 tests**. The new dashboard test loads Outfit, checks the KPI row at 1366×768, confirms the three catalog-backed stations, and opens Eco Quiz from its card. Existing tests cover dashboard refresh and filters, mocked admin authentication, player actions, publication, existing editors and responsive navigation.
- `flutter build web --debug --no-pub --no-web-resources-cdn` succeeded.
- Chrome opened **10 workspaces, 40 tabs and 52 contextual sections**. Verification covered browser Back and Forward, protected direct links and refresh, preview sign-out, the collapsed sidebar and drawer, and the Waste Item and Quiz Question forms.
- Chrome was checked at **1920, 1600, 1440, 1366, 1280, 1024, 768, 390 and 320 px**. The browser run found no page-level horizontal overflow, Flutter render overflow, unhandled exceptions, or failed image/font requests along those paths.
- Connected Supabase initialized in Chrome and showed the sign-in gate to an anonymous visitor. The workspace captures use the labeled local preview. Real administrator sign-in, live write verification and a complete accessibility audit remain outstanding.
- A disk-space interruption was resolved by compressing generated caches in place before the final successful run.

### Phase 02 screenshots

| Area | Chrome captures |
|---|---|
| Dashboard and shell | [1920×1080 dashboard and expanded sidebar](docs/phase02/dashboard-1920.png), [collapsed sidebar](docs/phase02/collapsed-sidebar.png), [admin sign-in](docs/phase02/admin-sign-in.png) |
| Management | [Players](docs/phase02/players.png), [Game Management](docs/phase02/game-management.png), [Stages & Levels](docs/phase02/stages-levels.png), [Waste Library](docs/phase02/waste-library.png) |
| Progression and reporting | [Shop & Economy](docs/phase02/shop-economy.png), [Challenges & Achievements](docs/phase02/challenges-achievements.png), [Leaderboards](docs/phase02/leaderboards.png), [Reports & Analytics](docs/phase02/reports-analytics.png) |
| Operations | [Content Management](docs/phase02/content-management.png), [System Settings](docs/phase02/system-settings.png) |
| Forms | [Waste Item dialog](docs/phase02/waste-item-dialog.png), [Quiz Question dialog](docs/phase02/quiz-question-dialog.png) |
| Responsive layouts | [1366×768 laptop](docs/phase02/laptop-1366.png), [768 px tablet](docs/phase02/tablet-768.png), [390 px dashboard](docs/phase02/mobile-dashboard-390.png), [390 px drawer](docs/phase02/mobile-admin-drawer.png) |

## Phase 01 scope

Phase 01 audits the existing web and Android applications, consolidates the admin navigation, and adds browser history and access gating. The next phase is a reusable admin design system. See [the roadmap](WEB_ADMIN_ROADMAP.md).

### Checkpoint and sources

The pre-edit checkpoint was commit `e76fc3c` on `main`. A local backup outside the checkout contains the original web source and tests, Git status, and the ten pending generated registrants. The registrant changes were present before this phase. Keep them separate from the web changes.

- `flutter_application_1/lib/main.dart` starts the Flutter web app. Its public site, admin login, admin shell, and feature files use Material and share the primary Dart library through `part` directives. Admin screens use stateful widgets, service adapters, bundled catalogs, and injected HTTP clients in tests.
- `ecosort_lobby/lib/main.dart` starts the Android expedition. Native storage and audio use the Android method channel. The player app uses local repositories, bundled data, and the separate Supabase client for account and pilot operations.
- Both packages require Dart 3.13.7-compatible SDKs. This checkout was tested with Flutter 3.47.9 and Dart 3.13.7. Major web dependencies include `supabase_flutter`, `http`, `web`, and `url_launcher`. The mobile package uses `supabase`. Consult each lockfile for the resolved versions.
- `assets/expedition/` contains the official wordmark, explorer mascot, lagoon, and exported game, waste, level, and quiz data. The web and Android logos and mascot images match. The Android sources contain 20 levels per game, 12 stages, up to 180 stars, 40 bundled specimens, 126 bundled quiz questions, eight equipment slots, and 38 achievements. Mobile profiles, campaign, wallet, customization, daily challenges, honors, learning evidence, and personal records are stored on-device.
- `supabase/` contains six migrations and a development seed. The documented backend applies to one shared project. The existing local configuration is ignored by Git.
- Baseline documentation includes the [web README](README.md), [Android handover](../ecosort_lobby/HANDOVER.md), [branding guide](../ecosort_lobby/ECOSORT_BRANDING_GUIDE.md), and [Supabase setup](../supabase/README.md).

## Implementation audit

| Area | Status and evidence |
|---|---|
| Public site | Implemented. Existing widget tests cover navigation, branding, About, reduced motion, trailer and download UI. Public rankings are labeled samples. Shipping a downloadable APK requires an actual file or configured URL. |
| Admin login and roles | Implemented. Mock-backed tests exercise a denied account and an admitted administrator. The live client initialized in Chrome; authenticated verification requires a designated real test administrator. |
| Dashboard | Partial. Existing tests verify date filters, data and unavailable states. The Supabase RPC covers registrations, latest sign-ins and submitted online quiz activity. Campaign, rewards and broader telemetry wait for Phase 04 and a mobile data source. |
| Players | Partial. The roster, detail, filtering and export flows exist. The Supabase roster derives account data and pilot activity. Full player administration waits for Phase 05 and needs authoritative Android records. Demo account changes are session-local. |
| Games and levels | Implemented editors, validation and previews. Existing tests cover settings, authorized HTTP changes, 60 imported levels, and drafts. The optional games service is a contract. Android still reads the bundled rules. |
| Quiz | Implemented admin Question Bank, topics and assignments. Mock-backed tests cover live calls and editor formats. Supabase publication affects the two supported Android pilot questions. Full campaign delivery and official scoring need separate integration. |
| Waste Library | Implemented bundled editor, category and material mapping, art and level validation. Existing tests cover edits and cross-links. The optional waste API is a contract. Mobile gameplay reads the bundled library. |
| Eco Archive | Implemented education editor and public read feed. Mocked publication is tested. The live public endpoint was reachable during the audit. The mobile Guide merges published fields for known item IDs. Discovery and Mastery reports cover pilot evidence; device evidence remains local. |
| Leaderboards | Existing preview flow is retained in debug demo. The connected console displays an unavailable state for official rankings. A shared campaign-session source and ranking policy are pending. |
| Reports | Existing sample reports and CSV are retained and labeled. Learning Analytics links to pilot-based Eco Archive analytics. Economy Analytics is a placeholder. |
| Security and settings | The console has protected routing, a live read-only admin identity, and Supabase logout. Demo profile, password, settings and audit UI are preserved. Live account editing, audit persistence, role management, maintenance and release configuration are pending. |
| Site and media | Existing website previews and bundled Media Library are preserved. The website CMS, mobile home updates, announcements, media uploads and support workflows are unfinished. |

Android account registration and password sign-in use Supabase when configured. The recovery screen exists; the configured Android adapter has no password-recovery capability. Remote account linkage and mobile sign-out are outside Phase 01.

## Navigation and route migration

The former sidebar held 22 destinations with in-memory accordion state. No browser deep links previously existed for those selections. The canonical URLs below use the default Flutter web hash route and are shown with the `#/admin/` prefix omitted. For groups with several contextual sections, the first section is the tab URL and subsequent sections append their hyphenated names. Legacy module names and common former menu slugs are recognized as aliases.

| Old menu or selection | New workspace and tab | Canonical route suffix | Existing page or compatibility |
|---|---|---|---|
| Dashboard / System Overview, Recent Activities | Dashboard / System Overview, Recent Activities | `dashboard/system-overview`, `dashboard/recent-activities` | Existing dashboard and activity; Game Overview and Quick Actions expose existing content. |
| Player Management / All Players | Players / All Players, Player Records, Account Management | `players/all-players`, `players/player-records`, `players/account-management` | Reuses roster and details; Records and Account Management guide users to a player profile. |
| Game Management / overview and three game sections | Dashboard / Game Overview; Game Management / Waste Catcher, Maze Waste Sorting, Eco Quiz | `dashboard/game-overview`, `game-management/{waste-catcher,maze-waste-sorting,eco-quiz}` | Existing overview and per-game panels. |
| Level Management / Stages, Levels, Unlock Requirements | Game Management / Stages & Levels | `game-management/stages-levels` | Existing campaign views and dialogs. Example alias `level-management/unlock-requirements`. |
| Eco Quiz Management / Question Bank, Topics, Level Assignments | Game Management / Question Bank | `game-management/question-bank` | Existing bank and editors. Topics and assignments are contextual sections. |
| Waste Library / items, categories | Waste Library / Waste Items, Categories & Materials | `waste-library/waste-items`, `waste-library/categories-materials` | Existing catalog, category and bin/material reference. |
| Eco Archive / specimens, classifications, quick reference, articles, discovery, mastery | Waste Library / Eco Archive | `waste-library/eco-archive` | All six existing read/publish/report surfaces. |
| Eco Shop | Shop & Economy / Cosmetic Catalog | `shop-economy/cosmetic-catalog` | Planned catalog, categories and featured items. |
| Economy Management | Shop & Economy / EcoCoins, Transactions | `shop-economy/ecocoins`, `shop-economy/transactions` | Planned wallet/rule and transaction tools. |
| Collection Management | Shop & Economy / Collections | `shop-economy/collections` | Planned ownership, equipment and entitlements. |
| Player Progression | Shop & Economy / XP & Ranks | `shop-economy/xp-ranks` | Planned XP rules, player levels, ranks and stars. |
| Daily Challenges | Challenges & Achievements / Daily Challenges | `challenges-achievements/daily-challenges` | Planned templates, scheduling, active list and history. |
| Hall of Honors | Challenges & Achievements / Hall of Honors, Reward Claims | `challenges-achievements/{hall-of-honors,reward-claims}` | Planned definitions/categories and reward tools. |
| Leaderboards / Rankings, Session Validation, Moderation | Leaderboards / Overall and three game tabs | `leaderboards/{overall,waste-catcher,maze-waste-sorting,eco-quiz}` | Existing sample filtering in debug demo; validation and moderation remain under Overall. |
| Reports and Analytics | Reports & Analytics / Game Sessions, Player Analytics, Learning Analytics, Economy Analytics | `reports-analytics/{game-sessions,player-analytics,learning-analytics,economy-analytics}` | Existing reports and CSV; Economy Analytics pending. |
| Website Management | Content Management / Website | `content-management/website` | Home and About previews. Games, FAQ and Downloads editors remain planned. |
| Announcements | Content Management / Announcements | `content-management/announcements` | In-App Notices and Scheduled Announcements are contextual planned sections. |
| Media Library | Content Management / Media Library | `content-management/media-library` | Existing bundled gallery and media-type sections. |
| New grouping for mobile home | Content Management / Mobile Home | `content-management/mobile-home` | Planned mobile content integration. |
| System Configuration | System Settings / General, App Versions | `system-settings/{general,app-versions}` | Existing Global Settings preview, planned maintenance and app versions. |
| Support Center | System Settings / Support | `system-settings/support` | Planned inquiries, bug reports and tickets. |
| Security | System Settings / Security, Audit Logs | `system-settings/{security,audit-logs}` | Admin identity, debug profile preview, sample audit UI, planned permissions. |
| My Account / Profile, Password, Logout | Fixed account area / Profile and password, Logout | `system-settings/security` for Profile and password | Legacy account aliases reach the profile. Logout is an authenticated action, so visiting an address has no logout side effect. |

The sidebar order is Dashboard, Players, Game Management, Waste Library, Shop & Economy, Challenges & Achievements, Leaderboards, Reports & Analytics, Content Management, and System Settings. An expanded desktop rail is 252 logical pixels wide, and an icon rail is 68. Below 920 pixels, the drawer uses a persistent account footer and independently scrolling navigation. Main tabs and contextual sections wrap and scroll with the page. The top bar reflects workspace, tab and contextual section. Existing editors and details continue to open in their original dialogs or page routes. Browser destinations represent the shell rather than individual records.

## Authorization and backend

The application recognizes Admin for the administrative console and Player for normal gameplay accounts. Public visitors have no account role. Supabase policies use authenticated database roles plus membership in `ecosort_private.admins`; the visible Super Admin label had no authorization meaning. No role values, grants, policies, migrations, backend credentials, or mobile code were changed.

The Router keeps the intended admin URL through the login gate. Successful login requires a Supabase session and the existing admin RPC check. The authenticated user ID scopes the in-memory gate, and a sign-out event clears it. A refresh requests login again and preserves the requested workspace. An unconfigured debug build provides the existing labeled demo login. An unconfigured release build displays an unavailable admin sign-in screen.

The checked-in RLS-enabled private tables and admin RPC checks remain in force. Existing RPCs cover the Question Bank and grading, player roster/profile, Dashboard, and Eco Archive content and analytics. The project contains no application Storage bucket policies, Realtime subscriptions, live ranking feed, shared campaign receipts, or authoritative game configuration feed in source.

### Phase 03 blockers

- Establish a small admin-access RPC independent of the full Question Bank response, and verify effective staging grants with separate test accounts.
- Decide how Auth identities map to Android saves before collecting campaign data. Preserve guest data and define remote sign-out and future account recovery.
- Determine ownership of stable IDs, published revisions, gameplay evidence, and media storage. Preserve the two existing classifications and mobile fallback rules.
- Define server-side validation and authoritative events before deploying campaign, economy, achievement, or leaderboard administration.

## Modified files

- Shell and browser routing in `lib/main.dart`, `lib/shared/admin_navigation.dart`, `lib/shared/admin_router.dart`, and `lib/shared/admin_workspaces.dart`.
- Sign-in and public entry in `lib/features/auth/login_page.dart` and `lib/features/public_site/public_home_page.dart`.
- Contextual routes and honest data states in `lib/features/leaderboard/leaderboard.dart`, `lib/features/reports_analytics/reports_analytics.dart`, `lib/features/security_logs/security_logs.dart`, `lib/features/shared/feature_table_widgets.dart`, and `lib/features/waste_categories/waste_categories.dart`.
- Updated existing widget navigation and added focused coverage in `test/widget_test.dart` and `test/admin_navigation_test.dart`.
- Phase documentation in the [README](README.md), this handover and [the roadmap](WEB_ADMIN_ROADMAP.md). Chrome captures are in `docs/phase01/`.

## Verification

- `flutter analyze --no-pub` passed with no issues.
- `flutter test --no-pub --reporter expanded` passed all 29 existing tests before adding focused coverage and all 31 tests after adding it. The focused tests cover protected initial URLs, legacy aliases, browser route events, account controls, responsive navigation and the collapsed desktop rail. The existing mocked Supabase test covers admin rejection and admission, protected data requests and logout.
- `flutter build web --debug --no-pub --no-web-resources-cdn` built successfully.
- A real Chrome session clicked 10 sidebar destinations, 40 tabs and 52 contextual sections in the local console preview. It verified Back, Forward, refresh with re-authentication, and preview logout followed by Back. Responsive shell checks covered 1920, 1440, 1280, 1024, 768, 390 and 320 pixels. The browser run reported no Flutter render overflow or unhandled exception.
- In a separate browser origin using the existing Supabase configuration, Chrome logged successful client initialization and displayed the admin login gate for a direct protected link. Real-account sign-in, publication, and live logout were outside this browser run.
- `git diff --check` passed. The pre-existing generated registrant status was preserved. The test and build commands produced ignored local outputs.

### Chrome screenshots

- [Desktop dashboard](docs/phase01/desktop-dashboard.png)
- [Desktop Game Management](docs/phase01/desktop-game-management.png)
- [Mobile admin drawer](docs/phase01/mobile-admin-drawer.png)
- [Protected admin sign-in](docs/phase01/protected-admin-sign-in.png)
