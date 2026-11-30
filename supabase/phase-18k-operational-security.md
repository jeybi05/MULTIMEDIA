# Phase 18K operational security

## Operator controls

- **System Settings → Global Settings** saves maintenance status, a public notice, and an optional minimum Android version in Supabase. Saves require a current revision and a reason. The version accepts three numeric components and serves as policy metadata. APK version, release notes, and official URL remain editable in **Content Management → Downloads** and follow Phase 18J’s publication rules.
- **Security Logs** reads persistent operational events and existing content, player, ranking, wallet, and ownership audit records. Search accepts an action, entity ID, actor ID, or reason. The view shows 25 events per page in UTC with before/after details where available. Successful writes and their new audit records commit together. Successful Web Admin sign-in records are deduplicated per Supabase session. Failed authentication remains in Supabase Auth logs.
- **Admin Accounts** lists existing admins for authorized staff. Owners can grant or revoke the admin role for another confirmed account by Auth user ID, with a reason. Owner membership is bootstrapped by a database operator. Permission changes revoke the affected account’s existing sessions so the user signs in again. The application never grants account owners through a client RPC.
- **Level Management → Versions** restores a previous immutable release with a documented reason. The restored rules receive a new version and the editor retains the draft. The audit entry records the prior, restored, and new version numbers.

## Maintenance policy

Android checks status on lobby entry, resume, and approximately every minute. It displays the most recently fetched notice during that lobby session if the network drops. Players can browse public content and read their account records. Admin recovery and authorized changes remain available.

The database pauses new online quiz attempts, campaign submissions, Shop purchases, and challenge or achievement claims. Existing pilot quiz attempts can still submit an answer. A game already open on Android can finish on the device. Campaign uploads blocked by maintenance remain queued and retry after reopening, subject to the original eligibility windows. In particular, a late upload can miss its Manila Daily Challenge window. Transactions and maintenance changes are serialized against each other using a transaction-level advisory lock.

## Data access and validation

All EcoSort private base tables have RLS enabled. Application roles have no direct grants on private tables, views, sequences, or routines. Public RPCs expose specific read projections. Privileged routines use an explicit empty search path and qualify application schemas. Protected calls validate a current session for the account, including expiration, confirmation, anonymous status, and bans.

| Domain | Client access and validation |
| --- | --- |
| Player profiles, sessions, campaign progression | Active player reads their own records. Staff use authorized roster, profile, and review functions. Campaign accepts validated receipts, deduplicates session IDs per player, and updates progression from recorded evidence. |
| Waste, Archive, quiz, campaign configuration | Guests can read published waste, Archive, and non-answer-bearing campaign data. The pilot grades an authenticated player’s attempt server-side. Authenticated campaign clients receive the published quiz plan and answers required for offline grading. Drafts, editing, and publication require a current admin session. |
| Wallet, transactions, and ownership | Account-scoped player functions and admin reports. Purchase checks the price, availability, level, ownership, and funds. Ledger, balance, and ownership are updated together with the wallet locked. Admin adjustments and verified ownership restoration require explicit authorization and recorded justification. |
| Daily Challenges and Hall of Honors | Active accounts can read their own records. Claims validate eligible evidence, reward version, and claim window where applicable. A unique claim plus the locked wallet prevents duplicate awards. Claims, ledger entries, and eligible cosmetic grants commit together. |
| Leaderboards and reporting | The public rankings expose published handles, approved avatars, and ranking metrics. Personal records require account ownership. Moderation and reports require admin authorization. Session review records actor, reason, and decision. |
| Announcements, release, and settings | Public reads use published projections, platform/audience rules, and server time. Operational status exposes only maintenance, its active notice, and version metadata. Settings, publishing, and permission writes require staff authorization. Audit history is read-only to clients. |
| Storage | Content media is private, with authenticated admin uploads and reads restricted to authorized admins or published references eligible for the requester. Waste and Shop artwork use public delivery buckets with admin-only uploads. Allowed image extensions, MIME types, and upload sizes apply. Existing file history remains available to referenced releases. |

## Findings and release dependencies

- Some inherited admin functions originally checked membership alone. This phase also checks active Auth sessions in the common admin gate. The database smoke tests cover expired and revoked sessions, suspended players, and role escalation.
- The mobile campaign validator checks submitted evidence against published game rules. It cannot establish that a human played an unmodified client. Published quiz answers remain readable by signed-in players for offline campaign play. Signed-out clients receive no campaign answers. Strong competitive integrity would require server-issued evidence or another trusted validation model.
- Public waste and Shop artwork can be fetched by object URL, including drafts whose URLs are known. Use the private content bucket for restricted material. Database testing exercises Storage policies and object metadata. Hosted upload and replay checks remain pending.
- A repository scan of tracked paths and reachable Git history found no apparent database passwords, service-role credentials, private signing keys, or production admin credentials in the patterns checked. Demo account values are present for the local preview. The scan is heuristic and covers the refs available locally. Use public publishable keys in clients and keep release signing files and service credentials out of Git. If a secret is discovered, revoke or rotate it first, redeploy with the replacement, and address all reachable Git history and copies.
- Web Admin password recovery is optional. Enable `ECOSORT_ADMIN_EMAIL_RECOVERY=true` for a deployment after configuring SMTP and including `{{ .Token }}` in the Supabase reset email template. Verify delivery, OTP expiry, invalid codes, and password reset with a dedicated admin account. [Supabase password authentication](https://supabase.com/docs/guides/auth/passwords)
- This migration and the new clients were verified locally. Deploying to `ecosort-dev`, bootstrapping the first owner, and testing hosted Auth, Android reconnect, and deployed Web Admin still require the project operator. Minimum Android version enforcement would require a trusted version mechanism and an explicit release policy.

## Rollout and verification

Apply [the Phase 18K migration](migrations/20261130001000_operational_security.sql) after Phase 18J. To enable role management, the database operator can designate an existing trusted administrator once. Use that administrator’s actual Supabase Auth user ID.

```sql
insert into ecosort_private.admin_owners (user_id)
values ('REPLACE_WITH_EXISTING_ADMIN_AUTH_UUID')
on conflict do nothing;
```

Run the updated Web Admin and Android app against the same development project. With a dedicated admin and two confirmed test players, enable maintenance, confirm the Android notice and blocked writes, reopen operations, confirm queued progress synchronizes, and check the audit entries. Use the two test players to verify ownership isolation, suspension, and role removal. Check public projections while signed out. Confirm the live release link through the existing download workflow.

## Actual local results

- The [operational security smoke test](tests/operational_security_smoke.mjs) passed against the complete migration chain in PGlite with modeled Supabase roles and sessions. It verified signed-out privileges, cross-account isolation, publishing and wallet restrictions, unearned claims, invalid and insufficient purchase requests, maintenance write blocks, stale settings revisions, audit integrity, rollback, session expiry, suspension, and owner-only role changes.
- The [content management](tests/content_management_smoke.mjs) and [admin analytics](tests/admin_analytics_smoke.mjs) smoke tests passed with the new migration installed.
- Passed 41 Flutter web tests and 146 Flutter tests in the Android app package. Targeted Dart analysis reported no issues in the Phase 18K implementation files.

## Modified implementation

- Database and tests under `supabase/migrations` and `supabase/tests`, linked above.
- Web Admin in `flutter_application_1/lib/features/security_logs/live_operations.dart`, `features/auth/login_page.dart`, `features/level_management/level_management.dart`, `features/level_management/campaign_editor.dart`, `shared/admin_workspaces.dart`, and `main.dart`.
- Android in `ecosort_lobby/lib/home/lobby_screen.dart` and `ecosort_lobby/lib/navigation/lobby_navigation.dart`.
