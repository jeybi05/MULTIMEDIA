# Phase 18F.1B — Cosmetic asset foundation

The shared Dart package is used by Web Admin and Android. Its compatibility
baseline is a regression fixture checked against the existing SQL seed, Android
catalog and renderer references. The apps still load the existing catalog.

## Manifest v1

The optional `eco_catalog.asset_manifest` object is separate from the legacy
`art` and `equipment_art` columns. It requires `schema_version`, `cosmetic_id`,
`category`, `asset_revision`, `mode`, `required_capability`, and `runtime`.
`thumbnail` is optional and has no effect on equipped art. Each runtime slot
contains an immutable bucket-relative path. Optional asset metadata includes
`source` and `processed` dimensions, `mime_type`, `byte_size`, and `sha256`.
Overlay mode requires the declared processed canvas to be 980×1220.
SQL compares declared MIME and size with available Storage metadata.
Browser-supplied dimensions, checksums and validation status are evidence for
draft work. They do not establish trusted validation.

`config` is allowlisted to a Maze `accent` or a single-bin `fallback_id`.
`validation` defaults to `unverified` and may be `browserChecked`.
`review_revision` is optional, must match `asset_revision`, and represents a
candidate review. Changing asset references, metadata, mode or config requires
a higher asset revision and clears review. Trusted approval and per-release
capability claims are reserved. Crop, focal point, alignment overrides,
additional texture slots, title styles, and border effects are reserved design
fields and are not serialized by v1. Alignment comes from the current renderer.

| Category | Supported source renderer and v1 manifest | Fallback and constraints |
| --- | --- | --- |
| Waste Catcher bins | `binsFull` uses green/blue/amber/red. `binsSingle` uses one of those slots. | Classic fills missing slots. Bundled references are 320×320 Classic and 290×290 for the other three sets. Preserve alpha and pad around the bin mouth. Art uses bottom-center contain. Normalized targets are `(.012 + .25 × slot, .805, .226, .165)`. Art bounds are approximately .234 of arena width by .172 of arena height. No alternate remote base yet. |
| Catcher background | `catcherScenery` uses `scenery`. | Original arena fallback, top-center cover, clipped arena, tint, lane marks and HUD. Portrait and square source images are accepted. |
| Living Maze | `mazeScenery` uses `scenery` and six-digit hex `accent`. Bundled themes retain their color config. | Current stage backdrop, fixed board and shared hedge texture. Use the existing 7×5 preview fixture later. |
| Mascot | `mascotSprite` uses `sprite`, `mascotOverlay` uses `overlay`. | Transparent renderer assets. Preserve proportional contain and the 980×1220 overlay canvas. Future preprocessing owns full-sprite baseline normalization. Shelly and splash animation remain bundled fallbacks. |
| Avatar | `portrait` uses `portrait`. | Square output for circle and rounded-square center cover. Equipped compatible portrait takes precedence over base identity in the current profile resolver. Public cross-surface resolution is future work. |
| Avatar border | `frame` uses `frame`. | Bundled programmatic color and thickness remain fixed. Uploaded frame needs a transparent center. The current renderer clips to the portrait. |
| Profile banner | `banner` uses `banner`. | Center cover and current readability gradient, with bundled Profile HQ fallback. Portrait source art is valid. |
| Player title | `titleText` uses the existing catalog name, an empty runtime map and optional cover. | Existing text renderer. Additional style configuration is reserved. |

Each v1 mode declares `cosmetic.<mode>.v1`. The checked-out Android source knows
these mode tags and schema 1. The release tag `ecosort-android-v0.1.0` points to
older bundled-catalog code. The distributed APK itself was not inspected.
There is no capability exchange in the legacy RPCs. A future release must serve
the compatible projection for both reads and purchases and enforce the same
gate in the transaction.

## Compatibility and shipping order

- Bundled rows use compiled runtime art, with legacy `art` as an optional
  thumbnail. Previously valid legacy custom rows use the typed adapter.
  Unknown or invalid versioned offers fail closed. An already-owned item
  keeps its ID, availability to its owner and equipped slot. If its remote
  manifest is invalid, Android uses a compatible bundled fallback where one
  exists. Image failure does not change ownership or balances.
- Hosted `01800`/ `01900` enforce the existing artwork and four-bin contract.
  Apply **02000 → 02100** as a coordinated, separately authorized rollout.
  `02000` understands legacy single bins, overlay mode, and review
  acknowledgment. `02100` adds draft manifest validation and
  `ecosort_eco_admin_save_asset_manifest`, using the existing admin guard and
  optimistic row revision. All versioned drafts are excluded from the sale
  path. New legacy single-bin and overlay offers are also held from sale until
  capability negotiation. Existing catalog records are not rewritten.
- The missing hosted equipment-audit trigger belongs to `01700`, which depends
  on `01600`. Those migrations are outside this rollout. Existing Shop audit,
  RLS, ownership, and Storage policies remain in effect.

## Storage and publishing lifecycle

Keep raw selection and temporary work browser-local, particularly confidential
or unreviewed material. The current public `eco-shop-art` bucket is not a
private staging area. The existing 3 MiB and PNG/JPEG/WebP constraints apply.
Use a new object path for each uploaded derivative. Write draft references only
after uploads complete. Failed uploads retain the current candidate. Failed
catalog saves are retried against the current row revision and may leave
unreferenced objects. Any future cleanup must check all drafts, legacy
references, live manifests, ownership and rollback retention, with a grace
period and a separate authorization step. Phase 18F.1B performs no deletion.

Before publication is enabled, harden the revision so approved thumbnails,
runtime variants and the previous compatible release can be resolved without
rewriting ownership or equipped slots. The server must check authorization,
object existence, slots, revision and client capability. A trusted decoder
must verify dimensions, alpha and hashes, and bind technical results and
human visual review to the candidate manifest and its hashes. SQL cannot
verify pixel transparency, subject or placement using Storage metadata.

## Phase 18F.1C workbench

**Create custom item** and edits to custom drafts use the workbench. Published
legacy items keep their existing editor. The workbench keeps originals in memory,
then encodes separate runtime variants and optional Shop thumbnails. The same
local processing path handles selected and dropped files. Preflight checks
the file signature and dimensions before decoding. Limits are 8 MiB per
source, 16 MiB of retained originals per editor, 4096 pixels per side and
8 megapixels decoded, and 3 MiB per processed file. Animated inputs are rejected.

Processing uses orientation as decoded by the platform and strips source
metadata by re-encoding. Avatar output is square with adjustable crop focus.
Scenery preserves its source ratio by default and can opt into a placement crop.
Frames and bins can be padded without stretching. Shelly overlays retain their
exact canvas and use the existing face-clearance validator. Browser encoding
uses WebP for opaque output when available, with PNG preserving alpha.
The processed bytes carry a SHA-256 checksum. Source originals and focal controls
are editor-session data. Reopened drafts expose saved processed assets and
metadata. Placement previews are representative, using Catcher geometry,
the 7×5 Maze fixture, and the existing mascot and profile placement patterns.

The pending `02100` also supplies a four-argument overload of
`ecosort_eco_admin_save_asset_manifest`. It creates or replaces an unowned
custom draft in one transaction using the existing catalog table, optimistic
row revision, and admin guard. Versioned drafts have no legacy artwork
requirement. A title can save without any images. The existing three-argument
function remains available. The workbench requires the manifest-enabled
catalog before uploading. Completed immutable uploads are reused on retry.
A duplicate-path response is accepted only if the fetched object matches
the candidate checksum. A lost RPC response can safely retry the same
draft ID, metadata, manifest and expected revision. Failed uploads leave
the prior stored manifest in place. Unreferenced objects are outside
this phase's cleanup scope.

**Rollout order remains 02000 → 02100.** Both are pending on the hosted project.
`01600 → 01700` remains separate. Versioned drafts stay outside player read and
purchase paths. Implement trusted pixel/hash validation, review bound to the
exact revision, immutable rollback retention, and client capability negotiation
before publication. Actual Android preview parity and signed-in uploads to the
hosted project still need verification. The next category phase is bin-template
workflow and placement parity.

Local verification passed 14 Web engine, contract, and artwork tests, one
Admin integration widget test, 12 Android regression tests, targeted static
analysis, and both isolated database smoke suites. The initial Chrome runner
ran out of compiler disk space. Automatic approval review did not execute the
retry due to the review service usage limit. Browser drag-and-drop and the
WebP encoding path still need a Chrome run. The native test exercises the
PNG fallback.

Workbench references: [editor](../flutter_application_1/lib/features/economy/cosmetic_draft_workbench.dart),
[image engine](../flutter_application_1/lib/features/economy/cosmetic_image_engine.dart),
[draft uploader](../flutter_application_1/lib/features/economy/cosmetic_draft_saver.dart).

## Phase 18F.1D bin collection editor

Full sets use independent green, blue, amber and red slots. Single overrides
save just the selected slot and the existing Classic fallback ID. The editor
exposes all four resolved slots and distinguishes custom and inherited artwork.
Incomplete full sets stay unsavable. Changing the override category or the
processed artwork changes the manifest asset revision and invalidates review.

Bin preparation scans decoded alpha inside the existing input limits, retains
every nonzero edge pixel, and rejects opaque, invisible, tiny, or impractically
shaped artwork. The measured 320×320 Classic canvas is the normalized output.
Auto Fit centers the visible shape and places it near the bottom, retaining
its proportions. Zoom, horizontal and vertical position, and safe padding can
be applied per slot. The renderer rejects clipping adjustments. A separate PNG
cover is composed from the four resolved sprites in category order. Draft
references use the actual processed dimensions, MIME, byte size, and SHA-256.
Alignment is baked into the sprite. The v1 runtime schema stays the same.
Originals remain session-local. Reopened drafts can use the saved processed
sprite as an adjustment source or accept a replacement original.

The Web preview reuses the Android opening and visual bounds constants. It
shows the original Android arena backdrop, category labels, lane markings,
drop target outlines, representative falling waste and a HUD. Tall and compact
viewport presets help review sprite scale. The preview is representative.
The Android arena widget tests use the real resolver and renderer, with a
simulated remote decode failure. Confirm physical-device appearance before
launch. The admin must review subject, category clarity, and the depicted bin
mouth visually.

Headless Chrome passed real bin image processing and opaque WebP encoding. The full mocked Admin browser test timed out and the isolated Chrome runner disconnected before reaching the drop test. Browser drag-and-drop and on-screen placement remain unverified. Local verification passed 19 Web unit tests, the Admin placement widget test, 13 Android regression tests, targeted static analysis, and isolated Supabase publication and purchase gates.

This phase adds no migration. Draft-only and purchase restrictions remain in
place. The pending Shop migration order is still **02000 → 02100**, independent
of the equipment-audit rollout. Phase 18F.1E should reuse the arena preview
for background cropping, safe gameplay areas, contrast and focal-point parity.

Bin references: [processing](../flutter_application_1/lib/features/economy/catcher_bin_processing.dart),
[shared placement](../packages/ecosort_cosmetics/lib/ecosort_cosmetics.dart),
[Android arena](../ecosort_lobby/lib/waste_catcher/gameplay/sorting_arena.dart).

Implementation references: [shared package](../packages/ecosort_cosmetics/lib/ecosort_cosmetics.dart),
[baseline](../packages/ecosort_cosmetics/compatibility_baseline.json),
[Web editor](../flutter_application_1/lib/features/economy/shop_economy.dart),
[Android resolver](../ecosort_lobby/lib/economy/cosmetic_catalog.dart),
[Catcher geometry](../ecosort_lobby/lib/waste_catcher/gameplay/sorting_board.dart),
[manifest migration](migrations/20261130002100_cosmetic_asset_manifest.sql).

## Smart Cosmetic Asset Studio rollout (18F.1E–18F.1M)

| Phase | Local implementation | Verification and remaining work |
| --- | --- | --- |
| 18F.1E Catcher backgrounds | Cover by default, optional focal crop and zoom, separate Shop image, tall and compact arena previews, and sampled contrast warnings. | Chrome create, process, save, reopen and publish with the local fixture. Production-sized on-device readability still needs review. |
| 18F.1F Maze themes | Scenery crop and zoom, editable hex accent with an image-derived suggestion, representative 7 × 5 preview. | Chrome lifecycle and Android scenery component checks. Fine placement and suggested accent interaction need a device/browser pass on the final build. |
| 18F.1G Mascot outfits | Transparent sprite trimming and placement, 980 × 1220 overlay validation, face clearance, original Shelly reference toggle. | Both modes passed Chrome upload-to-publish. Verify full-sprite placement and alignment across mobile surfaces on a device. Overlay placement is fixed to the existing renderer canvas. |
| 18F.1H Avatars | Square output with zoom and focal positioning; circular and rounded-square previews. | Chrome lifecycle and Android resolver/widget checks. Device-wide identity and restart verification pending. |
| 18F.1I Avatar frames | Square, transparent opening validation and placement controls. | Chrome lifecycle and Android portrait component checks. Device fit review pending. |
| 18F.1J Profile banners | Cover fallback, optional banner crop and focus, profile preview and readability warning. | Chrome lifecycle and Android backdrop component checks. Device readability review pending. |
| 18F.1K Player titles | Text-only runtime, optional Shop artwork, one-line title preview and 36-character limit for new published titles. | Chrome lifecycle and isolated database purchase/equipment completed. Device restart verification pending. |
| 18F.1L Publishing and Android | Exact saved revision validation, visual approval, immutable published artwork, management of availability/retirement, and capability-aware catalog and purchase. Android reuses the existing Collection, equipment and renderers. | Chrome used a local fixture with real image-byte checks. Isolated database tests exercised latest admin permissions, publication, wallet/ledger, collection ownership, equipment and retirement. Deployed Edge, APK, and hosted verification remain pending. |
| 18F.1M Integration testing | Eight category lifecycle checks in Chrome including both mascot modes and a bin override, isolated migration/security checks, and the existing 51-item Android baseline. | A complete signed-in Web-to-Android run over the same backend, device restart, and the full visual and failure matrix are pending. |

Publication accepts prepared RGB/RGBA PNG so the Edge validator can bound decoding
without a new dependency. Browser source uploads still accept compatible PNG,
JPEG, and WebP. Older WebP draft files can be reprocessed or replaced before
publication. The Edge function reads the saved manifest under the caller's
admin session, decodes the stored file, checks its exact SHA-256 and dimensions,
and verifies the transparency required by the renderer. Only the server-side
service role records the exact validation revision. The publishing RPC rechecks
that revision and the reviewing admin. Visual suitability remains a human check.
Publishing requires a price and preserves the existing campaign-level unlock.

The old mobile RPC path keeps serving legacy shop stock and owned records. New
Android clients request the versioned RPCs with their supported manifest modes.
The purchase gate sits in front of the existing wallet transaction and checks
capability before charging. The versioned item ID, immutable storage paths and
equipment IDs support normal refresh and fallback. Retirement preserves ownership.

Focused verification passed 21 Web unit tests, the upload widget regression, 14 Android-side Flutter tests, three Edge/decoder tests and three isolated database smoke suites. Chrome verified nine flows with no Flutter runtime exceptions. The final scenery hints were added after the browser build and covered by focused analysis and processing tests. The emulator was connected; a fresh isolated APK and same-backend device run remain pending. The workspace drive had under 1 GiB free.

### Release order

Confirm the hosted schema and existing Shop object policies first. The last
repository audit recorded 01800 and 01900 applied, with 02000 and 02100 pending.
Apply **02000 → 02100 → 02200** in the authorized environment, deploy
`validate-cosmetic` with its managed Supabase environment variables, then release
the updated Web Admin and a capability-enabled Android build. Equipment audit
migration rollout remains separate. Verify one signed-in flow per category in
the same environment before production publication. These steps require explicit
hosted authorization.

On December 2, 2026, the authorized backend rollout applied 02000, 02100 and
02200 and deployed `validate-cosmetic` to `ecosort-dev`. Read-only checks verified
all three migration records, 51 existing cosmetics, and the publish, mobile
catalog and purchase RPCs. Validator preflight returned HTTP 204 and anonymous
POST returned HTTP 401. The updated Web Admin and Android releases and
signed-in hosted purchase/equipment verification remain pending.

[Publication migration](migrations/20261130002200_cosmetic_publication.sql),
[Edge validator](functions/validate-cosmetic/index.ts),
[Android gateway](../ecosort_lobby/lib/economy/eco_gateway.dart).