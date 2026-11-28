# Phase 17 verification

## Implementation

The Phase 17 app includes a cinematic loading screen, Welcome, Login, Create Account, Forgot Password, guest access, Returning Player, identity setup, five-avatar selection, six field orientation chapters, Account Management, a guest-session confirmation, and development privacy and terms pages. The existing five-tab Home and player systems remain the protected local destination.

The official wordmark is bundled as transparent artwork. Image generation prepared a clean coastal outpost and a separately layered reference-derived thumbs-up companion. The brand elements, progress meter, panel borders, inputs, controls, and states render in Flutter. Dark teal glass, lime controls, cream and lime headings, and metallic corners follow the supplied account reference. The visual differences include the reconstructed scenery, text-labelled provider actions, and scrollable registration spacing for responsive validation and keyboard access. The game reuses one companion pose and the existing intermediate station images.

## Session and data evidence

The installed standard build migrated the original profile using local ID demo-player. Home restored Mika Reyes at level 3, with 1,360 XP, 17 stars, and two cleared campaign levels in each mode. The stored avatar ID is lin. The original campaign envelope includes five gameplay receipts, seven achievement unlocks, two reward claims, and three recent archive views. The SHA-256 hashes for the existing campaign record and the installation settings were identical before and after migration.

The isolated Android preview uses the existing ECOSORT_NEW_PLAYER build setting. Its namespace persists a genuinely new guest without sample XP, stars, or demo progress. This is the same app code with a different local session key and guest ID prefix. The standard APK uses the original production namespace.

## Boundaries

Guest play works offline. Online accounts, account recovery email, social sign-in, account linking, and cloud sync are deferred to Phase 18. Form credentials remain transient. Account linking and API details are provisional. Audio and haptic preferences are integrated and physical speaker or vibration behavior is outside the emulator verification. The Android OS shows its own launch treatment while the Flutter engine attaches.

See [authentication](../AUTHENTICATION_INTEGRATION.md), [onboarding](../ONBOARDING_INTEGRATION.md), [migration](../SESSION_MIGRATION.md), [backend contract](../BACKEND_AUTH_CONTRACT.md), [branding](../ECOSORT_BRANDING_GUIDE.md), [mascot](../MASCOT_ASSET_GUIDE.md), and the [design system](../DESIGN_SYSTEM.md).

## Verification results

- Flutter analyzer reported no issues. The final automated suite passed 111 tests, comprising 98 existing tests and 13 Phase 17 tests. There were zero failed or skipped tests in the final run.
- The standard Android APK built at build/app/outputs/flutter-apk/app-debug.apk. Android verification used the existing Pixel 6 emulator at emulator-5554, Android 15 API 35, 1080 × 2400. Installs used replacement mode and preserved application storage. The final standard app was foregrounded in the Pixel 6 window and produced zero error-level Flutter or AndroidRuntime entries in its restored session.
- Login and registration were tested with a synthetic address and password. Android showed required-field and email errors, password visibility, Remember me, provider availability, unavailable recovery, live strength, mismatched confirmation, terms acknowledgement, and unavailable registration. The submitted address and password were absent from local preferences.
- The isolated guest created an explorer using the Amara portrait and started at zero XP and stars. Restart resumed the Living Maze chapter. The walkthrough covered Previous, all six chapters, the sample sorting, maze and quiz feedback, completion, and successful restart after entering Home. A restart also preserved the signed-out state. Welcome, Resume Expedition and Continue Expedition restored the same local guest ID. The account editor opened from Account Management. Both completion and replay are covered by the automated no-reward persistence cases.
- The emulator registration was exercised at increased system text size with an active input. Small-screen keyboard insets, increased text, high contrast, reduced motion, and accessible dismissal and maze controls are also covered by focused widget tests.

- The emulator opened a live mission and reached the pause screen in Waste Catcher, Living Maze, and Eco Quiz. Eco Archive, Outpost Records, Player Record HQ, Hall of Honors, and Outpost Control Center opened. Help & Support and Account Management both opened the replay.

## Emulator captures

| Screen group | Actual Android captures |
| --- | --- |
| Branding and entry | [Splash](screenshots/phase17-splash.png), [Welcome](screenshots/phase17-welcome.png), [Guest access](screenshots/phase17-guest-access.png), [Returning player](screenshots/phase17-returning-player.png) |
| Authentication | [Login](screenshots/phase17-login.png), [Login validation](screenshots/phase17-login-validation.png), [Registration](screenshots/phase17-registration.png), [Strength](screenshots/phase17-registration-password-strength.png), [Registration validation](screenshots/phase17-registration-validation.png), [Recovery](screenshots/phase17-forgot-password.png) |
| Identity | [Setup](screenshots/phase17-identity-setup.png), [Avatar selection](screenshots/phase17-avatar-selection.png) |
| Onboarding | [Welcome](screenshots/phase17-onboarding-01.png), [Catcher](screenshots/phase17-onboarding-02.png), [Maze](screenshots/phase17-onboarding-03.png), [Quiz](screenshots/phase17-onboarding-04.png), [Progression](screenshots/phase17-onboarding-05.png), [Ready](screenshots/phase17-onboarding-06.png) |
| Account and restore | [Account](screenshots/phase17-account-management.png), [Sign-out confirmation](screenshots/phase17-sign-out-confirmation.png), [Restored standard lobby](screenshots/phase17-restored-lobby.png), [Increased text](screenshots/phase17-accessibility.png) |
