# Phase 18J content management

Apply [the Phase 18J migration](migrations/20261130000900_content_management.sql) after Phase 18I. Build the web and Android clients against the same Supabase project.

## Content controls

| Admin workspace | Published result |
| --- | --- |
| Content Management → Website → Home | The landing page's introduction, a notice in Learn, contact introduction, public contact email, and one labeled HTTPS link in Contact. |
| Content Management → Announcements → In-App Notices | Title, body, type, image, platform, audience, priority, start, and expiration. Use Save Draft, Preview, Publish, Unpublish, or Archive. |
| Content Management → Announcements → Scheduled Announcements | Announcements with a published start in the future, using the same editor. |
| Content Management → Mobile Home | Announcement entries for Android, using the same records and publishing rules as Announcements. |
| Content Management → Media Library | Upload, preview, and archive managed images. Choose a managed image in an announcement editor to attach or replace it. |
| Content Management → Website → Downloads | APK version, HTTPS download URL, SHA-256 checksum, release notes, and signed-release approval. Publish and Unpublish control the public Download EcoSort dialog. |

The site's Home headline, About narrative, Games, Learn guide, official artwork, navigation, leaderboard, Contact layout, and footer links keep their existing implementations. The Learn guide and leaderboard keep their existing Supabase sources. Website announcements appear below the hero. Android notices use a small home card with a tap-to-open detail view.

## Publishing and permissions

- Admin mutations and reads require a valid Supabase Auth session and a current EcoSort administrator grant. Private tables hold draft and published snapshots, attribution, media metadata, and an append-only audit trail. An expected revision prevents stale edits. Saving a draft leaves the current published version in place.
- Choose a date and time in the announcement editor. The pickers show Philippine time (UTC+8) and save UTC timestamps. **Immediately on publish** starts the notice at publication. **No expiration** keeps it active until unpublishing or archiving. Supabase checks the interval as start inclusive and expiration exclusive. The public feed returns up to eight active entries ordered by priority, start, and ID.
- Website announcements always target Everyone. Android supports Everyone, including guests, or Signed-in players with a valid, eligible account session. Each client requests its own channel. The website receives only published website fields, approved download information, and eligible notices.
- Android refreshes on entering Home, on resume, and once a minute while Home is visible. The current app session can show its last valid snapshot for up to ten minutes offline, bounded by each notice's server expiration. Account changes clear the cache. Images are fetched on demand in the detail view.
- Text fields accept plain text. Public URLs must use HTTPS with a named host and no user credentials or fragment. The administrator verifies the HTTPS destination and APK release before publication. Supabase stores the approval and checksum as metadata.
- The private `ecosort-content-images` bucket accepts PNG, JPEG, or WebP up to 3 MB. The browser checks the image header and decodability. Storage enforces the size and MIME allowlist. Registration verifies the uploader and uploaded object metadata. Signed-out reads are permitted for images on eligible published notices. The read policy permits direct retrieval and excludes listing and signed-link generation. [Supabase Storage helper functions](https://supabase.com/docs/guides/storage/schema/helper-functions)
- Replacement uploads a new object. Media used by a live or scheduled notice cannot be archived until the reference changes. Archived and previously published objects are retained with their audit references.

## Hosted acceptance

1. In Web Admin, upload a compatible image. Create a **Both** announcement with that image and save a draft. Confirm it is absent on Android and the signed-out website.
2. Publish it and refresh both clients. Check the visible title, message, and image. Edit the draft again and confirm the published version stays visible until republishing.
3. Schedule a second announcement for a short future interval. Check it before the start, while active, and after expiration. Test a **Signed-in players** notice on Android with a player account and with a guest.
4. Publish approved Home copy or contact information and refresh the signed-out website. Check the public leaderboard still shows the official results.
5. Open **Download EcoSort** before a release is approved. Confirm the unavailable message appears. When the team has signed a release APK, host that exact artifact at the approved HTTPS URL, record its version and SHA-256, and publish the release. Verify the dialog and download on an Android device.
6. Run the SQL regression from the repository root with `node supabase/tests/content_management_smoke.mjs` and `@electric-sql/pglite` available to Node. It models Supabase's database authorization and Storage metadata locally. A hosted upload and device smoke test are still required for rollout.

## Changed components

- Web Admin uses `lib/features/content_management/content_workspace.dart`, with routes in `lib/main.dart` and a launch action in `lib/features/dashboard/dashboard_ui.dart`.
- The public site uses `lib/features/public_site/public_home_page.dart` and `public_design.dart` for the approved copy, notices, contact fields, and download dialog.
- Android uses `lib/home/mobile_announcements.dart`, embedded by `lobby_screen.dart` and `eco_home_dashboard.dart`.
- The migration, this guide, the Supabase README, and the content regression tests document and exercise the publication workflow.

