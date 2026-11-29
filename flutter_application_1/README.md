# EcoSort Web

This Flutter project serves the EcoSort public website and administration console. See the [handover](HANDOVER.md) for the audit, route map and verification results, the [web design system](WEB_DESIGN_SYSTEM.md) for the Phase 02 visual foundation, and the [roadmap](WEB_ADMIN_ROADMAP.md) for upcoming phases.

Run the connected admin locally with the ignored Supabase configuration described in the [backend setup](../supabase/README.md).

```powershell
flutter run --no-pub -d chrome --dart-define-from-file=web/supabase.local.json
```

## Admin dashboard data

Set `ECOSORT_DASHBOARD_API_URL` at build or run time to connect the dashboard. For a web deployment, a same-origin route can use the administrator's existing server session.

```sh
flutter build web --dart-define=ECOSORT_DASHBOARD_API_URL=/api/admin/dashboard
```

The dashboard sends `GET` with inclusive `from` and `to` query parameters in `YYYY-MM-DD` format, based on the browser or device calendar. The backend must authorize the request and return an aggregate for that period. Account totals, active game modes, published levels, and active daily challenges represent current totals. The period controls the remaining summary values, charts, and recent activity.

Return a JSON object with `summary`, `charts`, and `activity` objects. Use these keys within each object.

| Object | Keys and values |
| --- | --- |
| `summary` | `totalRegisteredPlayers`, `activePlayers`, `newPlayers`, `totalGameSessions`, `completedGames`, `averageAccuracy`, `totalXpAwarded`, `totalEcoCoinsIssued`, `totalEcoCoinsSpent`, `activeGameModes`, `publishedLevels`, `activeDailyChallenges`. Use numeric values and percentage points for accuracy. |
| `charts` | `registrations`, `dailyActivePlayers`, `monthlyActivePlayers`, `gamesPlayed`, `gameModePopularity`, `averageAccuracy`, `levelCompletion`, `ecoCoins`, `cosmeticPurchases`, `dailyChallengeCompletion`. Each chart is an ordered array of points with string `label` and numeric `value`. Use percentage points for rate charts. For `ecoCoins`, `value` is earned and `comparison` is spent. |
| `activity` | `registrations`, `completedSessions`, `cosmeticPurchases`, `achievementUnlocks`, `challengeCompletions`, `contentPublications`, `administratorActivities`, `systemWarnings`. Each category is a recent events array with `title`, `occurredAt` in ISO 8601 with a UTC offset, and optional `detail`. |

Use `0` for a measured zero, empty arrays for a period with no matching records, and omitted keys for datasets the backend cannot supply. The local demo login grants access to the preview UI. The backend is responsible for its own session and permissions.

## Player management data

Set `ECOSORT_PLAYERS_API_URL` to an authenticated roster endpoint, such as `/api/admin/players` for a same-origin web deployment. When unset, Player Management uses the labeled demo roster with session-local edits and status changes.

| Request | Contract |
| --- | --- |
| `GET /api/admin/players` | Returns `{ "players": [...], "canExport": true }` with only the account records the current administrator is authorized to view. `canExport` authorizes exporting the returned roster. The client searches, sorts, and paginates these records and exports the filtered set. |
| `GET /api/admin/players/{id}` | Returns `{ "player": {...}, "sections": {...} }` for the requested player, with only authorized profile and history data. |
| `PATCH /api/admin/players/{id}` | Accepts `fullName`, `username`, and `email` for permitted profile edits. |
| `POST /api/admin/players/{id}/actions` | Accepts `action` with `suspend` or `reactivate` and a `reason`, `recoverPassword` to start the service's recovery flow, or `requestCorrection` with `area`, `reference`, and `reason`. The service records the administrator and applies or routes authorized requests. Successful writes return a `2xx` response. |

Player records include `id`, `fullName`, `username`, `email`, and a `status` of `active`, `suspended`, or `deactivated`. Optional fields include `avatarUrl` (HTTPS), `registeredAt`, `lastActiveAt`, `level`, `rank`, `xp`, `stars`, `ecoCoins`, and `gamesPlayed`. Use ISO 8601 timestamps and integer counts. The detail record's `permissions` array uses `editProfile`, `suspend`, `reactivate`, `recoverPassword`, `reviewSessions`, and `requestCorrection` to control the available actions.

Use section keys `progression`, `gameHistory`, `performance`, `wallet`, `collection`, `equipment`, `achievements`, `dailyChallenges`, `ecoArchive`, and `accountActivity`. Each section contains an array of records with `title` and a `fields` object of display labels and values. Use `flagged: true` for authorized suspicious session records. Use an empty array for a section with no records and omit a section when it is unavailable. The server enforces all access and export permissions and handles corrections through its review process.

## Game management data

The bundled [game catalog](assets/expedition/games/game_catalog.json) is the seed for `catcher`, `maze`, and `quiz`. It includes the current mobile campaign level IDs and rules, the waste item catalog, and supported Quiz formats. Regenerate it from the `ecosort_lobby` project after mobile rule or catalog changes.

```sh
dart tool/export_admin_game_catalog.dart
```

Waste Catcher starts with +100 points for a correct sort, −25 for a wrong bin, and −15 for a missed item, with a floor of zero. Maze wall contact blocks movement. Its scoring penalty applies when an item reaches an incorrect destination.

Set `ECOSORT_GAMES_API_URL` to an authenticated service base, such as `/api/admin/games` on the web app's origin. The admin requests a game at `GET {base}/{gameId}`. Return a JSON object containing `canEdit`, optional `general` overrides, optional `levels` keyed by level ID with `settings` and `published`, and optional `statistics`. Missing fields use bundled metadata or the unavailable statistics state.

The statistics object accepts `totalAttempts`, `completedSessions`, `failedSessions`, `averageScore`, `averageAccuracy` as percentage points, and `averageDurationSeconds`. `popularLevels` and `commonMistakes` are lists of `{ "label": "…", "count": 0 }`. `recentActivity` is a list of events with `title` and optional `detail` and `occurredAt`. Return empty lists for sections with no records.

Edits send `PATCH {base}/{gameId}` with a `general` patch or a `levels` map containing the selected level's `settings`. Keep IDs stable, enforce edit permissions on the server, and validate published settings against the actual mobile catalog, quiz selector, and maze templates. The local admin preview stores edits for the session. Applying published overrides on mobile requires a mobile configuration consumer and a shared service.

## Stage and level management

Level Management uses 12 stages and 60 stable level IDs read from the mobile campaign. Run `dart tool/export_campaign_index.dart` from `flutter_application_1` to refresh the campaign index and stage artwork. The exporter reads the mobile source and writes the generated files to the web admin project.

The campaign uses the same games API. GET responses may include a `stages` map keyed by stage ID and level entries with `campaign` (current metadata), `draft`, `status`, `version`, `completionRate` (percentage points), and `history`. The web admin sends stage updates in the `stages` map and level changes in the `levels` map. Each level change includes `expectedVersion` and `expectedDraft` so the service can reject stale updates. Apply permissions, publication validation, and version history atomically on the server. Keep player progress keyed to the existing level ID through edits and publication changes. Duplication creates a draft in another existing slot for the same game.

## Centralized waste library

Run `dart tool/export_waste_library.dart` from `flutter_application_1` to refresh the 40 official specimens and artwork from the sibling mobile project. Waste Catcher maps items to the stable category keys `biodegradable`, `recyclable`, `residual`, and `special`. Maze uses explicit `organic`, `paper`, `plastic`, `glass`, and `metal` mappings. The web Game Management, Level Management, and Eco Archive specimen views share the library.

Set `ECOSORT_WASTE_API_URL` to the authenticated library endpoint, such as `/api/admin/waste`. GET returns `canEdit`, `items` keyed by the permanent item ID, and optional `categories` keyed by the four stable category IDs. PATCH accepts `items` entries with `expectedRevision` and `record`, a `levelAssignments` map from level ID to a boolean indicating whether to assign that record, and category updates (`description`, `examples`, `preparation`, `artwork`). An uploaded PNG, JPEG, or WebP sprite is sent as an image data URL. Validate content and size on the server and return the stored HTTPS image URL in subsequent reads. Enforce authorization, immutable IDs, revision checks, valid bin mappings, publication requirements, and level compatibility in a single transaction with the games service. Level usage reads the campaign settings from that service. Without a waste endpoint, changes stay in the admin session.

For mobile synchronization, the shared service needs a published catalog feed with stable IDs, sprite URLs, classifications, educational fields, game assignments, and guide visibility. Mobile clients need to read that feed and fall back to their bundled catalog when offline. The web admin implements the editing and API contract. This repository has no deployed library endpoint or mobile feed consumer configured.

## Eco Quiz question bank

Run `dart tool/export_quiz_bank.dart` from `flutter_application_1` to refresh the bundled practice questions from the mobile source. The web admin uses the same six format IDs and topic IDs. Bundled questions use any compatible round slot. A question with `levelIds` set is restricted to those stable quiz level IDs. An empty list keeps the question out of campaign rounds.

Set `ECOSORT_QUIZ_API_URL` to an authenticated admin endpoint such as `/api/admin/quiz`. GET returns `canEdit` and `questions` keyed by question ID. Records use the shape generated in `lib/features/quiz_management/bundled_quiz_bank.dart` and can include `analytics` (`attempts`, `correct`, `incorrect`, and `incorrectResponses` entries with `label` and `count`). PATCH receives a `questions` map with `expectedVersion` and `record` for each change. The service should authorize edits, apply version checks, and validate format, eligibility, and published campaign coverage atomically. Analytics come from verified sessions.

The bundled practice answers are distributed with the app. Official online sessions require a separate player-facing service. At session start the server selects a snapshot of compatible published questions. Send only question text, artwork, and the choices, match inputs, or shuffled steps. Keep the answer keys, accepted orders, grading, and explanations on the server until submission. Authenticate the session, commit an answer before returning feedback, and keep offline practice submissions out of official competitive records. The admin API must remain separate from player traffic. This repository does not configure that session service or a mobile client for it.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
