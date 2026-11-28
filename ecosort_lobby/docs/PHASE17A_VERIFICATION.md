# Phase 17A verification

## Branding and startup

The previous leaf came from the same vector referenced by both AndroidManifest and the Android 12+ launch theme. Phase 17A replaces those references with the approved turtle portrait. The launcher has five legacy density buckets with standard and round masks, separate adaptive color layers, and a monochrome version. The launch theme uses a padded portrait badge during the Android-managed cold-start window.

The Flutter splash uses the approved background, wordmark, character composition, typography, and existing eight-chevron frame. The images decode before the first cinematic frame. Local storage checks, expedition lookup or new-player preparation, preferences, and destination readiness drive the meter. The track draws at zero and fills continuously from the left. It reaches full after preparation returns. The brief completion presentation and fade keep the session's navigation to a single destination. Reduced motion removes interpolation and the fade. The old fixed minimum splash timer was removed.

Login retains its glass panel, branding, fields, password visibility, Remember me, Forgot Password, registration link, and guest action. Google, Facebook, Apple, their separator, their availability dialogs, and the unused provider interface were removed. Local guest access operates offline. Online email authentication and recovery remain Phase 18 work.

## Actual verification

- Flutter analysis reported no issues. All 114 tests passed, including the original 111 tests after updating the retired provider expectation, plus three new startup tests.
- The standard debug APK built and installed in place on Pixel 6 emulator-5554, Android 15 API 35. The app package is org.ecosort.ecosort.
- The colored turtle icon appeared in both the launcher dock and app drawer. The cold-start recording shows the Android portrait badge, the cinematic splash with zero, partial, and full fill, and the restored lobby.
- Android Login showed required email and password errors and rejected a malformed email. Forgot Password opened and honestly reported that no reset email was sent. Create Account opened and returned to Login. The returning guest resumed the same expedition from Login. The Android UI tree contained none of the removed provider controls or their separator.
- The original Mika Reyes profile resumed at level 3 with 1,360 XP and 17 stars. Pre- and post-test hashes matched for the settings and all existing campaign envelopes. The existing session ID and completion flags matched after the sign-out and resume walkthrough. That walkthrough updates the normal session metadata timestamp.
- Waste Catcher, Living Maze, and Eco Quiz each opened and paused a live mission. The final standard build returned to the existing Home screen in the foreground. The restored app process reported zero error-level Flutter or AndroidRuntime entries. Fresh, returning, and retry decisions were also covered by automated tests.
- Android controls the duration of its native startup window while Flutter initializes. The recording uses a debug APK on one emulator at 720 × 1600. Android and debug-engine startup time varies with emulator load. Monochrome resources are packaged, and the launcher walkthrough used the regular color mode.

## Emulator evidence

| Area | Actual captures |
| --- | --- |
| Launcher | [Home dock](screenshots/phase17a-launcher-home.png) · [App drawer](screenshots/phase17a-launcher-icon.png) |
| Cold startup | [Recording](screenshots/phase17a-startup-recording.mp4) · [Android badge](screenshots/phase17a-native-launch.png) |
| Progress | [Empty](screenshots/phase17a-loading-start.png) · [In progress](screenshots/phase17a-loading-progress.png) · [Complete](screenshots/phase17a-loading-complete.png) |
| Auth and restore | [Login](screenshots/phase17a-login-refined.png) · [Registration](screenshots/phase17a-registration.png) · [Restored lobby](screenshots/phase17a-restored-lobby.png) |

See the [branding guide](../ECOSORT_BRANDING_GUIDE.md), [design system](../DESIGN_SYSTEM.md), [authentication integration](../AUTHENTICATION_INTEGRATION.md), and [backend contract](../BACKEND_AUTH_CONTRACT.md).
