# Phase 17 local sessions and migration

Android keeps the existing private SharedPreferences file, ecosort-local, in the app sandbox. Normal startup uses expedition-session-standard and the preview build uses expedition-session-new-player. Each session stores a stable campaign profile ID, active state, identity state, schema version, onboarding version and chapter, completion and skip flags, and creation and update times. Player name and avatar remain in the campaign record. Settings stay under their existing app-settings-default key and apply to this installation.

On first startup with a valid existing campaign, the session points to the original demo-player key, or to new-player in the existing preview namespace. The campaign repository retains its original baseline and loads stored profile fields and records. The migration writes session metadata only and marks onboarding complete for pre-Phase 17 explorers. A fresh guest receives a cryptographically random local identifier and an empty campaign. The identifier is committed before setup. If identity reaches disk before a session commit is interrupted, restart reconciles the original profile under the same ID.

| Stored state | Startup destination |
| --- | --- |
| Fresh installation | Welcome |
| Inactive guest | Welcome, with Resume Expedition opening Returning Player |
| Active guest with unfinished identity | Identity Setup |
| Active guest with unfinished orientation | Saved chapter |
| Active guest with completed or skipped orientation | Existing lobby |
| Single valid matching campaign with malformed metadata | Signed-out Welcome with the explicit resume path |
| Unsupported future version, ambiguous recovery or storage failure | Recoverable Retry screen |

Each action is guarded against simultaneous execution. Sign-out listens for committed storage changes before it removes the protected Navigator. Resuming an inactive expedition reuses its original identifier. The Android app excludes this preferences file from automatic Android backup and device transfer to match the local-only product scope. Android app data being cleared or an uninstall can remove these records.

The [local controller](lib/expedition/local_expedition.dart) owns the session gate. The [existing game persistence](lib/data/local_sorting_progress.dart) continues to own campaign records, archive and achievement data. The [Phase 17 tests](test/expedition_test.dart) include interruption, migration, recovery, and sign-out cases.
