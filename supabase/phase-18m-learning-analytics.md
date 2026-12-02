# Phase 18M learning analytics and Android contract

## Evidence and rules

- Learning Analytics counts answered item classifications from eligible, server-accepted Catcher and Maze campaign receipts, specimen-based campaign Quiz questions, and submitted specimen-based online pilot attempts. A matching question contributes one classification per answered pair. Unanswered, missed, unfinished, general quiz questions, practice, tutorial, unsynced and abandoned activity contribute no classification attempts. Stable receipt and attempt identities prevent retries from adding evidence.
- The UTC date filter uses server receipt/submission time, inclusive for the selected days. Accuracy is correct divided by answered classifications. Insufficient evidence is determined before mastery. Zero attempts have null accuracy. Historical classifications use the catalog or question snapshot where available and the immutable bundled baseline when applicable. Records without reliable category or material metadata count toward overall results and do not populate the unknown breakdown.
- The published policy defaults to 5 attempts and 80% mastery. It supports 3–100 attempts and a 1–100% threshold. The engine uses a rolling 30-day window based on server receipt or submission time. Category practice requires sufficient evidence, accuracy below the threshold, and at least two errors in that category. Specimen review requires sufficient recent overall evidence and at least two errors on an available specimen. An Archive article must be explicitly mapped to the qualifying category and still be available. Quiz and level recommendations choose an available level the player already attempted, with errors in the qualifying category. Report lists and individual history are bounded and labeled in Web Admin.
- Recommendations are derived records with stable kind/target IDs and the policy revision used. They are recomputed on refresh to reflect accepted evidence and available content. Only policy revisions are written. Publishing uses the current revision as an optimistic lock and leaves all gameplay and mastery evidence intact. Draft previews evaluate the supplied policy without publishing it.

## Android integration

Send `POST /rest/v1/rpc/ecosort_learning_me` with `{}` and the signed-in player's bearer session plus the project's publishable key. There is no player ID argument. The RPC checks the current active, confirmed player session and derives the identity from Auth. Guests, administrators, expired sessions and suspended users do not have a player feed. Admin RPCs are restricted to active staff sessions and are outside the Android contract.

| Response field | Shape |
| --- | --- |
| `schema`, `revision` | Contract version (currently 1) and published policy revision |
| `summary` | `attempts`, `correct`, `incorrect`, `accuracy` (percent or null), `status` (`insufficient`, `practice` or `mastered`), and `players` (0 or 1) |
| `categories[]` | `id`, `label` and the same rollup fields except `players`. Use the four existing category IDs. Render missing categories as insufficient evidence. |
| `recommendations[]` | `id`, `kind`, `targetId`, `category` (nullable), `game` (nullable), `title`, `reason`, `attempts`, `incorrect`, and `revision` |

| Kind | Destination |
| --- | --- |
| `article` | Open the matching entry by article ID in the existing Eco Archive content feed. |
| `specimen` | Open the matching specimen ID in Eco Archive after resolving it against the available catalog. |
| `category` | Open the existing training or classification guide for the category ID. If the installed client cannot preselect that category, show the recommendation reason and open the general training selector. |
| `quiz`, `level` | Open the existing campaign/mission briefing by level ID and game (`quiz`, `catcher`, or `maze`). Apply existing unlock, availability, and compatibility checks. These actions grant no unlocks. |

Refresh after sign-in and after a completed campaign receipt is accepted by Supabase. A locally queued session has no effect until sync. Keep any cached results scoped to the current account, label them as last synced while offline, and clear the active view on account switch or sign-out. Skip unknown schema versions, unsupported destination identifiers, and content no longer available. When no confirmed response is available, show an unavailable state. Android source integration is deferred.

## Development acceptance

1. Compare the authorized development project migration ledger and effective schema with the repository. Apply the additive `20261130001400` migration after `20261130001300` through the established development migration workflow.
2. In Web Admin, open **Reports & Analytics → Learning Analytics** and try date, player, game, level, category and material filters against known accepted sessions. In **Players → Learning Performance → Learning Progress**, compare classification counts, evidence status, recent assessments and recommendations.
3. Under **Recommendation policy**, preview a draft for a test player with repeated mistakes. Verify a low-evidence player shows insufficient evidence. Publish an approved test policy, confirm the version history and check the updated player feed. Use two dedicated player accounts and a signed-out session to verify RPC isolation.
4. Verify only on the development project. The Android launcher flow requires a future client implementation. Production query latency and hosted acceptance have not been measured in this phase.
