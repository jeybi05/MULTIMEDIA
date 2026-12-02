# EcoSort Supabase setup

### Website sections, media categories, and Admin economy rules

Apply [website sections and media](migrations/20261130002900_website_sections_and_media.sql), [economy rules](migrations/20261130003000_economy_rules.sql), and [rank names](migrations/20261130003100_rank_names.sql) in order after migration 02800 before deploying the updated Web Admin.

- **Website content.** Edit About, Games, and FAQ under Content Management. They share the existing Home draft and publication revision. The public website reads published content and keeps its bundled copy when a field is empty. The FAQ appears when at least one question and answer is published.
- **Media Library.** Artwork, Icons, and Game Assets are filters on the existing private Storage library. Existing uploads start in Images. Admins can choose a category at upload or move an existing image from its category menu.
- **Economy.** XP & Ranks reads the progression rules and cosmetic milestones. Admins can rename each rank under **Ranks** after migration 03100. The existing XP thresholds, starting levels, and unlocks stay fixed. Web player records and rank distribution use the updated names. Signed-in Android players receive the names on their next economy sync and retain the last valid names offline. Guest and older Android builds use bundled names. Reward Rules changes apply to new server-accepted campaign receipts and preserve past ledger amounts.
- **Admin account.** The account menu opens My Profile. Display-name updates use the current Supabase Auth account. Changing a password requires the account email’s reauthentication code. Verify code delivery and password change using a staging Admin account.

The content and analytics database smoke suites check category permissions, draft visibility, payout changes, and protection against stale saves. Use the Web Admin widget suite to exercise the client flows with mock HTTP responses.

Use one Supabase project for the web admin and mobile app. This migration sets up the Eco Quiz database and a one-question connection test. The web admin supports Supabase sign-in and Question Bank access. The mobile campaign uses its bundled question bank and can synchronize actual campaign sessions and progression.

## Set up a development database

For global settings, maintenance controls, admin permissions, and audit history, see the [Phase 18K rollout and security review](phase-18k-operational-security.md).

1. Create or select an EcoSort development project in the Supabase Dashboard.
2. Apply the [quiz migration](migrations/20261129000100_quiz_foundation.sql) in the SQL Editor, then run [the seed](seed.sql) in the same project. If you manage the project with the CLI, apply the migration through the CLI instead so it records migration history. Reserve the seed for new development databases. It inserts missing questions and preserves existing edits.
3. Create a test administrator and a separate test player under **Authentication → Users**. Copy the administrator's user ID and grant access from the SQL Editor.

   ```sql
   insert into ecosort_private.admins (user_id)
   values ('REPLACE_WITH_ADMIN_USER_UUID')
   on conflict do nothing;
   ```

4. From the project's **Connect** panel, get the **Project URL** and **Publishable key** for both Flutter clients. The database password and Supabase secret keys belong in server-side configuration.

To regenerate the development seed, run `dart tool/export_quiz_bank.dart --supabase-seed` from `flutter_application_1`.

## Connect the Flutter apps

### Eco Archive educational content

Apply [the Archive guidance migration](migrations/20261129000400_archive_guidance.sql) if it has not already run, then apply [the Archive content migration](migrations/20261129000500_archive_content.sql). Existing guidance publications stay available to both client versions.

- **Eco Archive → Specimen Library** publishes descriptions, HTTPS images, disposal instructions, safety reminders, and educational sources. Use an image URL accessible without a login. The mobile Archive uses its bundled picture when the URL is blank or the image fails to load.
- **Eco Archive → Classification Guide** publishes descriptions, examples, disposal instructions, safety reminders, and educational sources for the four official waste categories. Examples appear in the mobile Classification Guide and Quick Reference.
- **Eco Archive → Learning Articles** creates and edits articles and their sources. The mobile Archive opens articles under **Learning Articles**.
- **Eco Archive → Quick Reference** displays the published classification guidance and examples, with bundled guidance available when a category has no publication.
- **Eco Archive → Discovery Analytics** and **Mastery Analytics** require [the Archive analytics migration](migrations/20261129000600_archive_analytics.sql). Reports use submitted online Eco Quiz records from signed-in players. Matching is graded per specimen and mastery is evaluated per player and specimen. Local and offline campaign activity is not included.

Choose **Publish to Eco Archive**, then reopen the Archive in the updated mobile app while connected to the internet. Guest mode can read published content. The app falls back to bundled content when a fetch fails, or continues using the last successful response while the Archive remains open. These fields apply to the educational Archive. The mobile game art, scoring, bookmarks, and gameplay evidence use their existing data.

### Dashboard

Apply [the original dashboard migration](migrations/20261129000300_dashboard.sql) in sequence with the other migrations. Phase 18I expands `ecosort_admin_dashboard` for **System Overview** and **Recent Activities** and connects **Reports & Analytics** to Supabase. See the [Phase 18I analytics mapping](phase-18i-analytics.md) for the migration, reporting rules, and data sources.

### Player Management

On a project that already has the quiz migration, run [the player roster migration](migrations/20261129000200_player_roster.sql) once in the SQL Editor. Refresh **Player Management** in the Supabase-enabled web admin. The roster reads existing mobile signups from Supabase Auth and counts submitted online quiz attempts. Open a player profile to see recent records under **Game History** and game-specific metrics under **Performance**. Team administrators and anonymous users are excluded.

### Actual campaign sessions

Apply [the campaign sessions migration](migrations/20261130000100_campaign_sessions.sql) after the existing migrations. Use the same development project for both apps. Sign in to the Android app from the welcome screen and complete a campaign level in Waste Catcher, Maze Waste Sorting, and Eco Quiz. In the web admin, open **Player Management** and select the test player. Check **Game History** for completion status, score, accuracy, session duration, attempt number, and gameplay time. Check **Progression** for clears, unlocked levels, stars, and XP, and **Performance** for per-game summaries. The history shows the latest 100 campaign and pilot records combined.

To check offline replay, stay in the signed-in expedition, go offline, complete a level, then reconnect. The app retries saved runs on resume and periodically while it is open. After an app restart, sign back in to upload any pending records. The same session ID returns its original result on retry, and replays only award first-clear XP once per level. Existing device-only expeditions remain accessible from the guest entry point. Guest records have no account owner and stay on the device.

Campaign validation uses the bundled catalog snapshot in the migration. From `ecosort_lobby`, run `dart tool/export_campaign_catalog.dart` to regenerate the catalog SQL when preparing a migration for a future rules revision.

### Player profiles and account moderation

Apply [the player management migration](migrations/20261130000200_player_management.sql) after the campaign migration. Sign in with an account in `ecosort_private.admins`. Use **Player Management** to find a registered player and open their profile. **Gameplay & Progress** shows synced history, completed levels, XP, stars, and personal records. **Learning Performance** shows campaign quiz accuracy by topic. The profile displays pending states for wallet, purchase, ownership, achievement, and challenge records until those backend integrations provide data.

Use **Account Management** to suspend or reactivate a test player. Enter a reason. Suspension revokes the player's sessions and uses a finite 100-year Auth ban. Reactivation clears the ban so the player can sign in again. The status change and its audit entry are written in one transaction. **Account Activity** shows the administrator, timestamp, and reason.

For the completed individual profile views, apply [the player profile integration migration](migrations/20261130001100_player_profile_integration.sql) after Phase 18K. **Player Management → Player Profile → Rewards & Collection** then reads the selected player’s confirmed wallet and latest 100 transactions, owned and equipped cosmetics, Manila Daily Challenge progress, and Hall of Honors. The wallet totals cover the full ledger. The admin view reads current schedules and stored unlocks without granting rewards or creating schedule entries.

On the updated Android app, a confirmed player can save a display name and portrait from **Profile → Edit Profile**. The authenticated RPC checks account ownership and portrait eligibility. Profile revisions reject stale edits, and repeating an identical save is safe. A fresh device reads the shared identity after sign-in. Existing device-only identity values stay available until that player explicitly saves them or the same account already has a shared identity. The portrait is the base profile portrait and equipped cosmetics are managed through My Collection. Username comes from the existing account and synchronization leaves campaign progression and wallet history with their existing systems. An offline profile edit shows an error and the most recent saved identity remains readable.

To verify on the development project, sign in to Android, edit the display name and select a starter portrait, then open Profile HQ using that account on a second device. Search for the new display name in Web Admin and compare the player’s Wallet and Rewards & Collection tabs with their existing wallet, inventory, and reward records. Check on a second account with different records. Local database tests exercise unauthorized access, account isolation, avatar ownership, retry and stale-revision handling, and the per-player rewards projection.

#### Corrections

1. Open the player profile and choose **Request Account Correction**. Select the area and enter a work ticket or evidence reference and a reason. Copy the request ID from **Account Activity**.
2. A different authorized administrator examines the evidence and records a decision with **Review Correction**. The audit entry records the reviewer, decision, and rationale.
3. For an approved request, an authorized database operator uses a reviewed, domain-specific repair. Record the request ID, affected record IDs, before and after values, and verification results in the referenced ticket. If a repair procedure is unavailable for that backend, keep the ticket open. The console records the request and decision and leaves game and economy records to the approved repair.

### Waste Library and Eco Archive

Apply [the waste catalog migration](migrations/20261130000300_waste_catalog.sql) after the campaign and player management migrations. In Web Admin, open **Waste Library**. Use **Add Waste Item** or **Edit** to save a draft. Choose a category, a material, and the applicable game mappings. For Maze, choose a supported destination and a level with that destination. Upload a PNG, JPEG, or WebP up to 3 MB. The migration creates a public artwork bucket with administrator-only uploads. Use artwork intended for public display.

Choose **Published** in the editor and select the campaign levels, or use **Publish** on a saved draft. Saving a draft keeps the current release live. Publishing, unpublishing, and archiving create a new catalog version. A change is rejected if it leaves a Catcher level without items or a Maze level without a required destination. Android fetches the latest compatible release when you open a Catcher or Maze game screen and uses the bundled catalog when it cannot load a compatible release. Earlier sessions keep their original evidence and catalog version.

In **Eco Archive**, publish a specimen update, classification example, or learning article. Reopen the Archive in Android to verify it. Educational edits use the Archive feed and do not change the gameplay release. A published Waste Library item marked **Show in Eco Archive** supplies a stable specimen entry. Discovery and mastery reports use synced Catcher, Maze, and item-specific quiz actions. Inspect **Player Management → Learning Performance → Eco Archive** for an individual player's evidence.

Apply [the catalog history migration](migrations/20261130001200_waste_catalog_history.sql) after the existing player profile and operational security migrations. **Waste Library → Catalog History** lists published releases. Restore an earlier release with a reason to publish a new version using its items and level assignments. Restore keeps working drafts, historical releases, artwork, and session references. It rejects stale selections and releases that conflict with current campaign item requirements. **System Settings → Audit Logs** records the administrator, reason, and version numbers. Item previews show the recorded creation and update timestamps when available. Dates predating the new timestamp fields stay unset.

For the hosted check, create a clearly labeled test specimen with a valid image and assign it to a compatible test level. Verify the draft stays hidden, then publish and reopen the level and Eco Archive on Android. Preserve the version number, archive the specimen if the remaining pools permit it, and use **Catalog History** to restore that version. Confirm the restored release is the latest publish, the prior version is still listed, and the audit entry includes the reason. Run the existing [operational security smoke test](tests/operational_security_smoke.mjs) to verify restore, draft preservation, history, timestamps, stale requests, and incompatible pool rejection locally.

### Game configuration and campaign quiz publishing

Apply [the campaign configuration migration](migrations/20261130000400_campaign_config.sql) after Phase 18D. Edit a supported level and save a draft in **Game Management** or **Level Management**. Open it in **Level Management** to preview, validate, and publish. **Version history** can republish a previous configuration as a new release.

Published settings cover duration, lives or quiz energy, accuracy, score and completion targets, Catcher spawn timing and falling speed, first-clear XP, and compatible waste pools already assigned in Waste Library. Stage and unlock order, Maze layouts, and quiz slot types use their bundled Android definitions. Game and stage descriptions, artwork, and game-wide settings belong to the admin console.

Apply [the Phase 18E follow-up migration](migrations/20261130001300_campaign_level_presentation.sql) after the operational audit and waste catalog history migrations. **Level Management → Edit → General Information** publishes the level name, difficulty label, and **Available in Android** setting. Difficulty labels describe the level. Timers, lives, and goals have their own controls. Android updates the level list when entering or resuming the lobby and during periodic refresh, and checks availability when starting a new run. Offline clients use their last compatible cached configuration or bundled defaults. Paused levels retain clears and stars, and runs already started keep their original configuration. Playable level IDs and prerequisites stay fixed.

Restoring an older level publishes a new revision after the backend checks that its Catcher or Maze item pool still matches the current published Waste Catalog. If items or required Maze destinations are missing, the current revision stays active. Restore history and the administrator's reason are recorded in **System Settings → Audit Logs**.

In **Question Bank**, save a draft, assign it to levels with compatible slots, and publish. Use **Version history** to publish an earlier question as a new version. Archive or unpublish a question to withdraw it from future plans. Android fetches the published configuration when a run starts, uses the most recent compatible cached release offline, and falls back to bundled rules and questions if needed. Completed sessions keep the release versions they used. The connected campaign quiz replaces the pilot button in Android, and historical pilot attempts stay in the admin records.

To verify live, publish a changed timer, a Maze time limit, and a question assigned to a compatible mission. Start the affected levels from Android and compare the timer, Maze settings, and regular campaign question with Web Admin. For availability, finish a run after the administrator pauses its level, check that the result is saved, then check that a new run is blocked after synchronization. Restore a compatible revision and confirm its new version in history and Audit Logs. Check offline launch using a device that previously synchronized the relevant version.

### Shared EcoCoins, Shop, and My Collection

Apply [the Phase 18F economy migration](migrations/20261130000500_economy.sql) after Phase 18E. On a project that only has the earlier Quiz and Archive migrations, apply the missing [campaign sessions](migrations/20261130000100_campaign_sessions.sql), [player management](migrations/20261130000200_player_management.sql), [waste catalog](migrations/20261130000300_waste_catalog.sql), and [campaign configuration](migrations/20261130000400_campaign_config.sql) migrations in that order first.

Phase 18F seeds the stable IDs from Android's cosmetic catalog and creates private wallet, ledger, ownership, and equipment tables. The Android app previously kept all of these in its local save. Guests continue to use that save. Signed-in players see the last confirmed server balance, and the wallet lists queued campaign results separately.

- Campaign results accepted by the Phase 18E validator award 50 for the first clear, 20 per newly earned star, 30 for the first flawless clear, 250 per stage, and 100 per newly reached campaign XP level. Successful replays award 10, capped at 50 per Manila day based on server receipt time. First clears, milestone rewards, and replays have unique ledger keys. Failed, practice, and tutorial runs are excluded. XP continues through its existing pipeline. Daily and Honors claims remain local.
- The purchase RPC checks the authenticated player, account eligibility, availability, minimum campaign player level, current price, ownership, and balance. The wallet row stays locked through the ledger insert and ownership grant. A second purchase of the same item returns its already-owned status. A price change requires a fresh confirmation.
- Open **Shop & Economy → Cosmetic Catalog** to create an offer from a compatible Android item or edit an existing one. Publish with a price and availability, or retire the offer to stop sales. Supported PNG, JPEG, and WebP uploads up to 3 MB appear in shop previews. Equipped bin skins, backgrounds, themes, and other cosmetics continue to use their bundled renderers. New renderers and category changes require a mobile release. Included items grant permanent access, and retired purchases remain in the owner's collection.
- **EcoCoins**, **Transactions**, and **Collections** read confirmed balances, issuance and Shop spending totals, rewards, purchases, ownership, and equipment. Each list returns up to 200 rows. A member of the admin group with an active session can make audited corrections through `ecosort_eco_admin_adjust` and restore verified ownership through `ecosort_eco_admin_restore`. The adjustment requires a unique operation UUID, signed delta, and reason. The restoration requires an evidence reference. Both record the administrator. The monitoring UI is read-only.
- The migration backfills wallet rewards and level cosmetics from server-accepted campaign records. Signed-in equipment is chosen again in My Collection, then restores on other devices. Older local ownership can be restored by an administrator after verifying independent evidence. Device-local coins and purchases cannot confer server balances or entitlements. The campaign validator checks uploaded evidence against game rules. It does not attest a device or run gameplay itself.

To verify on the development project, sign in on Android with a confirmed player account, clear a campaign level, and refresh **EcoCoins Wallet**. Publish an affordable cosmetic in Web Admin. Buy it, check the deduction and timestamp, and equip it in **My Collection**. Sign in on a second device to check ownership and equipment restoration. In Web Admin, check **Transactions** and **Collections**. Increase an offer price while its purchase dialog is open to verify a fresh quote is required. Retire the purchased offer and confirm it remains usable by its owner. For a two-connection race, use the same test account on two devices with distinct offers that it can afford individually but not together. Submit both concurrently and verify one purchase and one deduction. Use a second player to verify wallet and ownership isolation.

### Daily Challenges and Hall of Honors

Apply [the Phase 18G migration](migrations/20261130000600_progress_rewards.sql) after Phase 18F. It adds private challenge templates, versioned daily schedules, deduplicated session contributions, honor definitions, unlocks, featured honors, and reward claims. Every claim locks the shared wallet and commits its claim record, ledger entry, and applicable cosmetic entitlements together.

- **Daily Challenges** retain the twelve bundled templates and a rotation with up to one challenge per game mode. Supported objectives include completed sessions, completion of a specific level, correct actions or quiz answers, minimum accuracy, flawless clears, and best stars per distinct level. Web Admin can publish or archive templates and schedule them for a future Manila date. Scheduled entries keep a copy of the published rules and reward amount. To withdraw a future entry, remove the schedule as well as archiving the template.
- **Daily eligibility** uses Manila midnight. Both the recorded end time and the server receipt must fall in the scheduled day. Same-day delayed submissions can qualify. Sessions received on a later day can still count toward lifetime honors. A completed Daily reward can be claimed through the next two calendar days. Claiming all three mode rewards in that window unlocks the 150 EcoCoins daily bonus. The Android board shows confirmed progress and reports how many campaign sessions are awaiting sync. Its history displays the latest 14 days with recorded progress.
- **Hall of Honors** retains all 38 artwork and achievement IDs. It evaluates server-accepted campaign, quiz, and Archive evidence. Unlock records pin the rule version and reward amount at unlock, so edits and archival preserve historical unlocks and claims. Shared progress backfills from validated server evidence. Device-only unlocks and claims remain in the local save. Signed-in rewards go through the shared EcoCoins ledger. Guest rewards use the existing local flow. Daily claim XP remains part of the guest flow and is outside the shared ledger.
- **Web Admin** shows per-schedule participation and completion, individual Daily progress, honor unlock counts, recent unlocks, and claim history. The monitoring RPC returns up to 180 schedules and 200 rows each of progress, unlocks, and claims.

For live verification, open **Challenges & Achievements → Daily Challenges → Templates** and publish a test template for one campaign clear. Schedule it for a future Manila date and check **Scheduling**. To test immediately, use an eligible template from today's rotation. In the updated Android app, sign in as a test player and open **Home → Daily Challenge**. Progress must advance after a qualifying campaign result syncs. Claim the reward and check the amount under **Reward Claims** and **Shop & Economy → Transactions**. In **Hall of Honors**, use a new test player to check **First Expedition**, claim its reward, and verify both the timestamp and wallet entry. Use a second account to verify isolation. Check an older unclaimed daily board after the claim window closes to confirm it displays as expired.

### Official leaderboards and personal records

Apply [the Phase 18H migration](migrations/20261130000700_official_rankings.sql) after Phase 18G. Android, Web Admin, and the public site use the same ranking function. There is one row per player per board.

| Board | Official metric | Tie-breaks |
| --- | --- | --- |
| Waste Catcher | Highest server-calculated score on an eligible clear with baseline rules. Progress and speed can affect runs through the original rules. | Higher accuracy for that score, earlier server receipt, then stable account order. |
| Maze Waste Sorting | Highest server-calculated score on an eligible baseline clear. Fastest completion is tracked separately for each maze in Personal Records. | Higher accuracy for that score, earlier server receipt, then stable account order. |
| Eco Quiz | Highest server-calculated score on an eligible baseline campaign mission. | Higher accuracy for that score, earlier server receipt, then stable account order. |
| Overall | Sum of best stars per distinct eligible campaign level, up to 180. | Higher weighted accuracy across those selected runs, earlier server receipt of the final selected result, then stable account order. |

Daily, Weekly (Monday start), Monthly, and All Time use Manila time and the server receipt timestamp. Late uploads enter the period in which they are received. Campaign session IDs are unique per account. Ranked sessions require a validated clear, positive duration and graded evidence. Practice, abandoned and tutorial runs, failed runs, moderated sessions, suspended accounts, guests, and admin accounts are excluded. Official boards accept bundled rules or published level rules that exactly match the baseline, the seeded waste catalog or compatible bundled fallback, and bundled quiz plans. Later waste releases and published quiz plans stay outside the boards until score comparability has been established. A mode's best-score board uses raw scores across eligible missions of that mode. Mission lengths and scoring opportunities can vary across baseline levels.

| RPC | Access and result |
| --- | --- |
| `ecosort_rankings` | Public. Mode, period, page (1-based), page size (1–100), optional username search. Returns rank, sanitized username or fallback, bundled avatar ID, score/stars, accuracy, completed-run count, and pagination. A signed-in player can also see their own placement outside the page. Searches retain official ranks. No emails, account UUIDs, session IDs, or histories appear. |
| `ecosort_personal_records` | Active player, own account only. Returns independent best score, best accuracy, and highest stars per game plus fastest time per Maze level. Each record points to the winning eligible result. Lower attempts cannot overwrite higher records. |
| `ecosort_ranking_review_queue` | Active admin. Filters accepted sessions and eligibility by game, period, username, and exact player or session ID. Provides aggregate scoring evidence, release versions, and review history. Requests rejected before a campaign row is created are outside the queue. |
| `ecosort_ranking_review` | Active admin. Invalidates or restores an existing session with a reason and the expected last review ID. Appends actor, reason, action, and time to the ranking audit trail. Restoration still requires baseline eligibility, and moderation affects only rankings and shared personal records. |

Use two confirmed player accounts and complete baseline missions in the same game. Compare the same period and mode in **Android → Leaderboard**, **Web Admin → Leaderboards**, and the public **Leaderboard**. Confirm your own rank in Android and inspect **Profile → Personal Records**. In Web Admin, choose **Session Validation**, search for a test session, invalidate it with a reason, refresh the standings, then restore it under **Moderation** and check the audit history. Verify the public view in a signed-out window.

The existing validator checks submitted results against campaign rules. It does not attest physical play, provide anti-cheat telemetry, or detect modified clients. Public usernames must match the allowed handle format and use a generic fallback otherwise. Avatar IDs are limited to the bundled allowlist.

To create a local Android test build, use `flutter run` or `flutter build apk --debug` from `ecosort_lobby`. Phase 18J's **Download EcoSort** button reads the approved release from Supabase. See the [content management guide](phase-18j-content-management.md) for the migration and signed APK publication steps.

On first launch in the configured Android app, choose **Create Account**, confirm your email if required, then choose **Log In**. For public signups with email confirmation, configure custom SMTP. Supabase's default sender delivers only to project team addresses. [Supabase SMTP documentation](https://supabase.com/docs/guides/auth/auth-smtp)

For a normal local Android debug run, copy `flutter_application_1/web/supabase.local.json` to `ecosort_lobby/assets/branding/supabase.local.json`. Run `flutter run` from `ecosort_lobby` with an Android device selected, or start its `lib/main.dart` from the IDE. The debug app reads that ignored file automatically. Release APKs get the settings from the packaging script or `--dart-define-from-file`.

To run the web admin locally, create `flutter_application_1/web/supabase.local.json` with `ECOSORT_SUPABASE_URL` and `ECOSORT_SUPABASE_PUBLISHABLE_KEY`. From `flutter_application_1`, run `flutter run -d chrome`. A localhost debug run reads the ignored file automatically. For a configured release build, pass `--dart-define-from-file=web/supabase.local.json` or provide the two build settings directly. Open **Admin Login** and use the email and password from Supabase Authentication. Live web sessions stay in memory. Other admin modules use their existing data sources.

The Supabase-enabled Question Bank calls the RPCs below. The mobile integration will use the same project URL and publishable key with its own Supabase Auth session.

| Caller | RPC | Parameters and result |
| --- | --- | --- |
| Web admin | `ecosort_quiz_admin_bank` | Returns the bank and verified submission counts. |
| Web admin | `ecosort_quiz_save` | Pass `question_id`, `expected_version` (`null` for a new question), and `question` (the editor record). Returns the saved version. |
| Mobile player | `ecosort_quiz_start` | Pass a published `question_id`. Returns an `attemptId`, the prompt, and client-safe choices, steps, or specimen IDs. |
| Mobile player | `ecosort_quiz_submit` | Pass `attempt_id` and `answer`. Use the IDs from this attempt. A choice uses an option ID, matching uses a specimen-to-destination object, and sequencing uses an ordered array of step IDs. Returns correctness and explanation after storing the answer. |

Start the connection test with `claim-source`, a True or False question with no image dependency. Confirm that an admin can load it, a test player can answer it, and the admin sees the attempt. The database holds a snapshot per attempt and accepts one submission from its owner. The pilot takes a question ID directly. Campaign round selection, mobile artwork mapping, official competitive scoring, and offline synchronization need separate app integration.
