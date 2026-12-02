# EcoSort authentication integration

## Player email confirmation

Android can confirm a signup by entering the emailed one-time code in **Verify
Email**. The screen also opens after an unconfirmed login and can resend a code
for a pending signup. A verified code returns a Supabase player session and
opens the same account flow as password login.

The existing Supabase confirmation email can also be used. Copy its original
confirmation link without opening it and paste it in the app. Android verifies
it with the configured Supabase project and ignores its browser redirect.

For hosted rollout, install an Android build with the code entry screen and
keep email confirmation enabled. Where Supabase allows custom templates, the
[code-only template](../supabase/templates/confirmation.html) is available.
The hosted Free project rejected that template using default SMTP. Use
**Resend confirmation** for an expired email and check signed-in Eco Shop access.

### Public signup rollout

Enable custom SMTP in the hosted project's
[SMTP settings](https://supabase.com/dashboard/project/movpqzfzwdayqoseshxj/auth/smtp)
using a transactional mail provider and a verified sender. Enter the SMTP
credentials in Supabase. Apply the code-only **Confirm sign up** template after
SMTP is active. Supabase's default sender is limited to pre-authorized
addresses and does not support template changes on this Free project.
[Supabase SMTP documentation](https://supabase.com/docs/guides/auth/auth-smtp)

Test a signup with an address outside the Supabase team. Verify receipt,
expired-code resend, and Android sign-in. With code-based signup, verification
completes in Android. Any Auth emails that still use browser redirects need a
working HTTPS callback in the hosted project's URL configuration before those
flows are released.

EcoSort opens with a cinematic Flutter splash, then routes into the local expedition flow. Welcome offers offline guest play, login, registration, and development privacy and terms information. Login includes email and password, password visibility, Remember me, and recovery. Create Account and the offline guest action sit directly below the submit area. Registration includes five validated inputs, a live strength meter, matching confirmation, and acknowledgement. Recovery validates the address and reports the service state.

| Area | Implementation |
| --- | --- |
| Startup and protected routes | [Expedition app](lib/expedition/expedition_app.dart) and [local controller](lib/expedition/local_expedition.dart) |
| Login, registration and recovery | [Auth screens](lib/expedition/auth_screen.dart) and [validation and repository](lib/expedition/auth_repository.dart) |
| Welcome, guest access and resume | [Welcome flow](lib/expedition/welcome_screen.dart) |
| Identity | [Setup and avatar picker](lib/expedition/identity_setup.dart) |
| Account Management | [Player Record HQ integration](lib/profile/player_record_flow.dart) and [account screen](lib/expedition/account_management.dart) |

The production remote repository advertises empty capabilities and returns service unavailable. Phase 17A removed the Google, Facebook, and Apple controls, their notices, and their repository contract. Supported entry methods are local Guest Mode and the email forms prepared for Phase 18. Passwords and the Remember me choice live only in the auth route's form state. Autofill remains available for entry, and the application cancels the form's autofill save context. The setup display name, chosen avatar ID, and the guest's session routing information are persisted.

Profile, settings, archive, achievements, leaderboard, and campaign still use the existing local repositories. Account Management opens the existing Profile editor and the same updated data powers Home and Player Record. Sign-out acknowledges queued settings and campaign reads, commits inactive session metadata, then replaces the Navigator with Welcome and its guest resume action. Existing gameplay data stays in the same campaign store. Help & Support opens the tour, and About EcoSort describes the local session and unavailable account capabilities.

The scene uses real Flutter input, checkbox, button, focus, scroll, and semantics widgets. Increased text sizes can expand the panels past the viewport. The scroll view remains usable above the keyboard. The graphics and accessibility preferences govern interface motion and contrast.

See [session migration](SESSION_MIGRATION.md), [onboarding](ONBOARDING_INTEGRATION.md), [backend contract](BACKEND_AUTH_CONTRACT.md), and the [Android screenshot directory](docs/screenshots).

## Phase 17A startup presentation

The first painted Flutter frame shows the decoded cinematic scene at zero. The bootstrap coordinator reports completed local checks, the applicable expedition or new-player preparation, preferences, and destination readiness. The display interpolates forward to the latest milestone. It reaches 100% after the real preparation completes, then hands off to the single destination for the current session. The removed minimum splash timer is no longer part of initialization. The short completion frame and fade apply when motion is enabled.
