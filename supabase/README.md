# EcoSort Supabase setup

Use one Supabase project for the web admin and mobile app. This migration sets up the Eco Quiz database and a one-question connection test. The web admin supports Supabase sign-in and Question Bank access. The mobile campaign uses its bundled question bank and can synchronize actual campaign sessions and progression.

## Set up a development database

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

Apply [the dashboard migration](migrations/20261129000300_dashboard.sql) to `ecosort-dev` in the SQL Editor. The web admin uses `ecosort_admin_dashboard` for **System Overview** and **Recent Activities**. The inclusive date filter uses UTC. Active players are distinct players with a submitted online quiz answer or whose latest sign-in is in the selected period. Select **Online Quiz Submissions** in Recent Activities to check the mobile pilot. Full campaign, economy, and challenge metrics depend on their own data integrations.

### Player Management

On a project that already has the quiz migration, run [the player roster migration](migrations/20261129000200_player_roster.sql) once in the SQL Editor. Refresh **Player Management** in the Supabase-enabled web admin. The roster reads existing mobile signups from Supabase Auth and counts submitted online quiz attempts. Open a player profile to see recent records under **Game History** and game-specific metrics under **Performance**. Team administrators and anonymous users are excluded.

### Actual campaign sessions

Apply [the campaign sessions migration](migrations/20261130000100_campaign_sessions.sql) after the existing migrations. Use the same development project for both apps. Sign in to the Android app from the welcome screen and complete a campaign level in Waste Catcher, Maze Waste Sorting, and Eco Quiz. In the web admin, open **Player Management** and select the test player. Check **Game History** for completion status, score, accuracy, session duration, attempt number, and gameplay time. Check **Progression** for clears, unlocked levels, stars, and XP, and **Performance** for per-game summaries. The history shows the latest 100 campaign and pilot records combined.

To check offline replay, stay in the signed-in expedition, go offline, complete a level, then reconnect. The app retries saved runs on resume and periodically while it is open. After an app restart, sign back in to upload any pending records. The same session ID returns its original result on retry, and replays only award first-clear XP once per level. Existing device-only expeditions remain accessible from the guest entry point. Guest records have no account owner and stay on the device.

Campaign validation uses the bundled catalog snapshot in the migration. From `ecosort_lobby`, run `dart tool/export_campaign_catalog.dart` to regenerate the catalog SQL when preparing a migration for a future rules revision.

### Player profiles and account moderation

Apply [the player management migration](migrations/20261130000200_player_management.sql) after the campaign migration. Sign in with an account in `ecosort_private.admins`. Use **Player Management** to find a registered player and open their profile. **Gameplay & Progress** shows synced history, completed levels, XP, stars, and personal records. **Learning Performance** shows campaign quiz accuracy by topic. The profile displays pending states for wallet, purchase, ownership, achievement, and challenge records until those backend integrations provide data.

Use **Account Management** to suspend or reactivate a test player. Enter a reason. Suspension revokes the player's sessions and uses a finite 100-year Auth ban. Reactivation clears the ban so the player can sign in again. The status change and its audit entry are written in one transaction. **Account Activity** shows the administrator, timestamp, and reason.

#### Corrections

1. Open the player profile and choose **Request Account Correction**. Select the area and enter a work ticket or evidence reference and a reason. Copy the request ID from **Account Activity**.
2. A different authorized administrator examines the evidence and records a decision with **Review Correction**. The audit entry records the reviewer, decision, and rationale.
3. For an approved request, an authorized database operator uses a reviewed, domain-specific repair. Record the request ID, affected record IDs, before and after values, and verification results in the referenced ticket. If a repair procedure is unavailable for that backend, keep the ticket open. The console records the request and decision and leaves game and economy records to the approved repair.

### Waste Library and Eco Archive

Apply [the waste catalog migration](migrations/20261130000300_waste_catalog.sql) after the campaign and player management migrations. In Web Admin, open **Waste Library**. Use **Add Waste Item** or **Edit** to save a draft. Choose a category, a material, and the applicable game mappings. For Maze, choose a supported destination and a level with that destination. Upload a PNG, JPEG, or WebP up to 3 MB. The migration creates a public artwork bucket with administrator-only uploads. Use artwork intended for public display.

Choose **Published** in the editor and select the campaign levels, or use **Publish** on a saved draft. Saving a draft keeps the current release live. Publishing, unpublishing, and archiving create a new catalog version. A change is rejected if it leaves a Catcher level without items or a Maze level without a required destination. Android fetches the latest compatible release when you open a Catcher or Maze game screen and uses the bundled catalog when it cannot load a compatible release. Earlier sessions keep their original evidence and catalog version.

In **Eco Archive**, publish a specimen update, classification example, or learning article. Reopen the Archive in Android to verify it. Educational edits use the Archive feed and do not change the gameplay release. A published Waste Library item marked **Show in Eco Archive** supplies a stable specimen entry. Discovery and mastery reports use synced Catcher, Maze, and item-specific quiz actions. Inspect **Player Management → Learning Performance → Eco Archive** for an individual player's evidence.

### Game configuration and campaign quiz publishing

Apply [the campaign configuration migration](migrations/20261130000400_campaign_config.sql) after Phase 18D. Edit a supported level and save a draft in **Game Management** or **Level Management**. Open it in **Level Management** to preview, validate, and publish. **Version history** can republish a previous configuration as a new release.

Published settings cover duration, lives or quiz energy, accuracy, score and completion targets, Catcher spawn timing and falling speed, first-clear XP, and compatible waste pools already assigned in Waste Library. Stage and unlock order, Maze layouts, and quiz slot types keep their Android definitions. Game and stage metadata saved in the web editor is used in the console. Changing the underlying mechanics or campaign structure requires an app update.

In **Question Bank**, save a draft, assign it to levels with compatible slots, and publish. Use **Version history** to publish an earlier question as a new version. Archive or unpublish a question to withdraw it from future plans. Android fetches the published configuration when a run starts, uses the most recent compatible cached release offline, and falls back to bundled rules and questions if needed. Completed sessions keep the release versions they used. The connected campaign quiz replaces the pilot button in Android, and historical pilot attempts stay in the admin records.

To verify live, publish a changed timer and a question assigned to a compatible mission. Finish any running session and start the affected levels on Android. Confirm the new timer and question, then check that the completed runs still appear under the same player and level IDs in Web Admin.

To distribute a local Android test build, run `flutter_application_1/tool/package_android_download.ps1` before building the website. It places `web/downloads/ecosort.apk` in the web project for **Download App**. Deploy the web build with that file or set `ECOSORT_ANDROID_DOWNLOAD_URL` to a hosted HTTPS APK. Public releases should use your release signing configuration.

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
