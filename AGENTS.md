# EcoSort development workflow

## Scope and inspection

- Implement only the explicitly requested phase and its agreed scope. Use [Web Development Progress](flutter_application_1/WEB_DEVELOPMENT_PROGRESS.md) to check phase status and prerequisites. Tracker entries do not authorize work.
- Inspect the relevant files, existing behavior, tests, and necessary dependencies before editing. Use targeted searches, reuse evidence from unchanged files, and avoid unnecessary repository-wide scans.
- Reuse existing implementations and keep changes focused. Preserve completed EcoSort UI, branding, assets, animations, and functionality except where the requested phase explicitly changes them. Avoid unrelated refactoring.
- `flutter_application_1` is the Flutter Web Admin and Public Website. `ecosort_lobby` is the Flutter Android app. `supabase` is the shared backend. During web-only work, do not modify Android source code.

## Shared backend and security

- Coordinate Supabase schema, RPC, policy, and migration changes across affected clients. Check compatibility, permissions, migration order, and rollback or recovery before rollout.
- Never expose privileged credentials. Keep secret keys, passwords, tokens, and connection strings with credentials out of client code, Git, logs, screenshots, and reports.
- Never fabricate data, functionality, or test results. Label preview data and unverified behavior explicitly. Never compromise security or correctness to reduce tool usage.
- Do not automatically commit, push, deploy, or modify production data. Each requires explicit authorization.

## Verification and reporting

- Run focused tests first. Run broader suites when technically necessary, especially for shared behavior. Record what actually ran, what passed or failed, and what remains unverified.
- Capture screenshots only when essential. Do not print complete source files in chat.
- Keep intermediate commentary and completion reports concise.
