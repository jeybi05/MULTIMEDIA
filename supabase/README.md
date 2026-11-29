# EcoSort Supabase setup

Use one Supabase project for the web admin and mobile app. This migration sets up the Eco Quiz database and a one-question connection test. The web admin supports Supabase sign-in and Question Bank access. The mobile campaign still uses its offline question bank.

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

On a project that already has the quiz migration, run [the player roster migration](migrations/20261129000200_player_roster.sql) once in the SQL Editor. Refresh **Player Management** in the Supabase-enabled web admin. The roster reads existing mobile signups from Supabase Auth and counts submitted online quiz attempts. Open a player profile to see the latest 100 submissions under **Game History** and overall pilot accuracy under **Performance**. Team administrators and anonymous users are excluded. Account management actions and campaign progress are outside this read-only connection.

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
