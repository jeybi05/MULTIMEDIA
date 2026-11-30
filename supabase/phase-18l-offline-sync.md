# Phase 18L offline sync and save recovery

## Local storage and data authority

Android’s `ecosort/local` channel commits the private `ecosort-local` SharedPreferences file. Android backup and device-transfer rules exclude that file. Existing profile keys remain in place and these saves need the same Android package and app data to be recoverable.

| Data | Authority and offline behavior |
| --- | --- |
| Supabase player identity | Supabase Auth owns the account identity and session. The subsequent [player profile integration](migrations/20261130001100_player_profile_integration.sql) enables cross-device display name and portrait, and shows the account username. Android retains the last confirmed identity and keeps onboarding state in the device save. |
| Gameplay history and campaign progress | Android holds complete local receipts for offline play. The server validates and stores accepted sessions per player. Pulls merge by stable session ID and advance the account cursor with the same local write. Server receipts resolve overlaps. Local-only or pending sessions can still appear in device history and affect local level availability. |
| Scores, stars, XP and personal records | Official records use eligible server evidence. Best scores and stars increase independently, first-clear XP is awarded once per level, and fastest eligible Maze times improve independently. Android can show provisional achievements in local campaign play through its level and XP display. Local wallet reward XP contributes only to guest play. |
| EcoCoins, transactions, purchases and ownership | Supabase is authoritative for signed-in players. Ledger, balance and grants commit atomically on the server. An offline or unconfirmed request does not grant anything locally. The wallet and compatible catalog can retain the last confirmed data in memory for the active account. The guest ledger remains device-local. |
| Equipped cosmetics | Server-confirmed ownership and equipment determine signed-in loadouts. The client renders supported bundled assets. Cosmetic preview flags remain local to the player. |
| Daily Challenges and Hall of Honors | Supabase owns signed-in progress, historical versions and claim status. Guest progress and rewards remain local. Delayed campaign evidence can count for lifetime progress when validated. The Manila Daily Challenge window still uses the server’s receipt rules. |
| Eco Archive | Device discovery and mastery use recorded evidence. Web Admin uses server-accepted evidence. Archive bookmarks and reading history stay in the current local profile. |
| Published campaign, quiz and waste content | Server releases are authoritative and immutable. Android opens each session with compatible published data when reachable, a validated cached response when available, or bundled rules and content. Quiz caches separate guest and signed-in audiences. Existing historical receipts keep their original release identifiers. Rollback republishes an earlier rule set as a fresh version. |
| Shop, challenge, achievement and announcement feeds | Shop purchase terms are checked again on the server. Unknown or incompatible cosmetic offers are skipped locally. Claims use server versions. Unknown achievement IDs have no bundled visual and are skipped. Signed-in challenge and achievement views require the service. Notices keep a short, audience-scoped in-memory cache and expire from the UI. |
| Audio, graphics, accessibility and other settings | Device-wide preferences apply to all local profiles. They have no server merge. |

## Local migration and recovery

1. The old files are located by namespace. `demo-player`, `new-player`, and the generated guest IDs are local expeditions. A Supabase sign-in opens only its `account-<Auth user ID>` storage and rejects a mismatched migration owner.
2. An existing account save with a supported version is parsed before migration. Its original JSON is committed once under `recovery-account-<Auth user ID>`. The main envelope then receives an idempotent `campaignMigration` marker with schema, owner, status and queue counts. If writing the updated envelope fails after a backup is committed, the next sign-in resumes preparation and reuses that backup. Malformed or newer envelopes remain in place for recovery.
3. The upgrade preserves all existing gameplay history, bookmarks, local achievement data, and cosmetic data. It normalizes the existing outbox to unique IDs attached to campaign receipts. Only that account’s previously queued evidence is eligible for automatic server submission. An unqueued historical receipt remains local unless the matching server history confirms it.
4. An ambiguous guest save remains playable as its own expedition. Guest coins, purchases, unlocks and achievements are never attached to a new account automatically. Existing server-backed progression, cosmetic entitlements, and honors restore from the server. Device-only entitlements can be restored to the shared collection by an authorized admin only when independent evidence supports the existing Phase 18F correction workflow.

If a save fails to load, keep the existing app installed and retain its data. Retry with the same account. If the error persists, collect the source and recovery key with a developer on a debuggable build and protect those files as private player data. The shipped app performs no automatic replacement from a recovery copy. Replacing an envelope would omit later offline records and requires comparing both versions and the server history first.

## Synchronization contract

- Each completed or failed supported campaign creates one stable session ID. Android commits the receipt and its outbox entry together. Supabase serializes writes per player and accepts repeat submissions of the same payload idempotently. A reused ID with different data is rejected.
- Sign-in, completed games, foreground resume and a 20-second timer request synchronization. There is one in-flight cycle. It pulls committed pages before pushing, which recovers lost acknowledgements and prerequisites completed on another device. A late response is applied only while the same account and local store are active. Logging out clears the active view, timer, and account references. The original account keeps its queue.
- A transient network or server failure pauses subsequent cycles with exponential backoff. A timed-out submission or missing campaign prerequisite records a per-receipt retry deadline beginning at 10 seconds and capped at 320 seconds. Those deadlines survive restart. The timer can add up to 20 seconds before the next poll while the app is running. The next successful pull can acknowledge a receipt even if its retry deadline has yet to pass.
- Invalid evidence or an ID conflict leaves a visible rejected status in the wallet’s sync summary. The receipt remains on the device. If a conflicting receipt exists on the server, its record wins and the original payload is retained with the rejection. Fix incompatible code or content before an administrator evaluates a correction. Avoid changing the session ID to force an upload.
- Auth refresh can resume an active account after a temporary connection failure. An ended Auth session clears the active account view and requires signing in again. Android retains tokens in memory, so after a process restart the player signs in again to reopen that account. Guest play remains available without credentials.
- Wallet mutations and reward claims require confirmation and have no offline transaction queue. After a lost response, refresh the wallet and its source screen before retrying. The existing backend purchase-by-item and versioned claim keys protect against duplicate deductions and rewards.

## Files and database

- Android sync and account handling are in `ecosort_lobby/lib/data/campaign_sync.dart`, `data/local_sorting_progress.dart`, `expedition/local_expedition.dart` and `main.dart` under the package’s `lib`.
- Compatibility and sync feedback are in `data/campaign_configuration.dart`, `data/published_waste_catalog.dart`, `economy/eco_store.dart`, and `economy/eco_shop_screen.dart`.
- The persisted migration marker, recovery copy and retry state are Android changes. The already installed Supabase campaign, economy, rewards and configuration RPCs provide idempotency and historical records. Phase 18L requires no database migration or web deployment.

## Verification and remaining limits

All 151 Flutter tests passed. They cover offline play in all three campaign modes, reconnecting and recovering a lost acknowledgement, reopening a persisted queue, second-device restoration, local account switching, ended authentication, interrupted migration, invalid data handling and cache fallback. Targeted Dart analysis found no issues. Three database smoke suites passed against the complete migration chain in PGlite. They exercise duplicate submissions, conflicting IDs, incremental reads, failed and repeated purchases, repeated achievement claims, reporting totals, and rollback without loss of version history.

The debug APK built and installed over the connected phone’s existing debug build. A checksum confirmed that the save file was unchanged by installation. EcoSort started a process and the save remained readable. The phone was locked, so the UI and hosted sync still need a test with two Supabase accounts.

For that test, use an in-place update with the same application ID and signing key. Sign in, play offline, force-close after saving, reconnect and sign in again. Verify one accepted result in Web Admin. Use a second test account before returning to the original account. Repeat on a second device to confirm the server’s records restore there. Leave legacy and rejected data in place until verified.
