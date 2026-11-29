# EcoSort web design system

## Global workspace layout

Protected workspaces fill the area between the sidebar and the browser edge. Use 22 px horizontal gutters on desktop, 16 px on tablets and 12 px below 480 px. Expanded and collapsed rails use the same gutters. Align primary tabs, panels, banners and tables to that workspace. Keep prose, individual controls and dialogs at readable local widths.

Use the Players-derived pearl surface `#FBFEFC`, primary jade `#007649` and mint table header `#E9F5EE`. Use the shared panel heading, labeled status and notice components. Primary tabs have a jade selection state and contextual tabs use a lighter tint. Use the balanced grid for comparable cards with content-sized heights. Tables fill the card on desktop and use internal horizontal scrolling when their minimum column widths exceed the card.

## Phase 02C player components

The Players workspace uses a compact forest-overlay hero with the official lagoon and explorer. Reserve artwork for introductions and campaign cards. Use reusable player identity cells with initials when no verified avatar exists, aligned summary cards, compact responsive rows, grouped profile tabs and section-specific data availability notices. When the backend provides count denominators, use a flat labeled proportional bar for pilot results and use counts alone for a single observation.

## Phase 02A.1 sidebar and dashboard composition

Keep the approximate 70–20–10 color relationship. Neutral panels and workspace backgrounds occupy most of the screen. Deep forest and teal anchor navigation and the hero. Reserve lime, emerald, amber and violet for selection, calls to action and game identities.

Use group captions and dividers for the ten fixed destinations. The expanded rail's masked lagoon, official turtle and grounding shadow sit above its persistent account footer. The art is static and yields space on short windows, compact rails and drawers. At 920 px the layout switches between rail and drawer.

On Dashboard, share the same top and bottom panel edges at content widths of 880 px or more. Stack the panels below that threshold. Use category-tinted icon tiles, short action titles, regular grid footprints, and focus and hover states. Planned tiles label their status and open their existing workspace. The full-width report action has a disabled state until a reportable summary is available.

Use compact selectors, a small selected-point chip and a subdued plot grid. Count axes use whole numbers for sparse count series. Tooltips supplement the selectable point readout. Recent Activity pairs the category selector with its activity count and keeps event rows compact.

## Phase 02A dashboard refinement

The Dashboard is a single scrollable workspace. Its header aligns the date toolbar with the page introduction. Primary metrics follow a compact lagoon and mascot hero. The three station cards show their artwork at its original 2:1 ratio. The existing orange, emerald, and violet accents distinguish stations. Shared neutral panels retain forest shadows, and KPI cards add tinted edges and dimensional icon tiles. Three small mobile assets provide a compass, daily calendar and trophy in relevant metric cards.

Analytics use a Flutter custom painter for axes, gridlines, trend paths, columns and proportional rings. Controls, values, labels and point targets remain Flutter widgets. Counts and trends use the existing summary payload. Readouts stay above the plot, and pointer hover, tap and keyboard activation select values. Long axes scroll within the plot. Zero, loading, request failure and unavailable states have distinct text. Large date ranges display the returned observations once calendar completion would exceed 366 days.

## Phase 02 visual direction

The console pairs the cinematic Tideglass Outpost world with a practical administration workspace. The original web interface used one dark header and rail, generic outlined chips, and a long dashboard that put quick actions ahead of performance information. Phase 02 adds a light workspace header, a compact navigation rail with a clear selection marker, a wrapped segmented tab system, a layered artwork banner, compact metric cards, and identifiable game station cards.

The shared components are integrated into the existing Flutter pages. The route scheme, RPCs, repository adapters, form validation, pending workspaces, and role gate continue to use the Phase 01 architecture.

## Color

| Category | Tokens | Use |
|---|---|---|
| Neutral, approximately 70% | Workspace `#F4F7F3`, panel `#FDFEFC`, border `#DCE6DE`, ink `#142E28`, muted ink `#566C63` | Tables, form fields, header, dialogs, supporting cards and content. |
| Brand, approximately 20% | Forest rail `#102F29`, selected forest `#235646`, pale rail text `#F0F8F3` | Sidebar, account controls, illustrated hero and section headers. |
| Accent, approximately 10% | Emerald `#146B4C`, lime `#B7EC8E`, light selected surface `#DFF2E5` | Primary actions, focus, active indicators and selected tabs. |
| Status | Success `#176148` / `#E6F5EB`, caution `#785312` / `#FFF3D5`, danger `#902B2B` / `#FBEAEA`, neutral `#566C63` / `#EFF3F0` | Text and icon indicators for publication, verification and planned states. |
| Game stations | Waste Catcher `#A65319`, Living Maze `#217352`, Eco Quiz `#6541A2` | Artwork captions, game tools and category accents. |

Representative foreground/background ratios are 14.30:1 for main text on the panel, 5.23:1 for muted workspace text, 6.49:1 for white on the emerald primary action, and 6.18:1 for the lime selected nav label on the deep selected surface. Illustration overlays and individual legacy controls still warrant review against a complete accessibility audit.

## Typography, rhythm and responsive grid

- Outfit is bundled from the mobile application with its OFL license. It supplies the admin page, body, form and control hierarchy without a remote font request.
- Display sizes are 34, 28 and 23; section and card titles are 19, 16 and 14; body and metadata are 14 and 12 logical pixels. Dashboard metrics and roster values request tabular numerals.
- The rhythm uses 4, 8, 12, 16, 20, 24, 32 and 40 px increments. Standard panel corners are 16 px, inputs and actions use 10 px, and dialogs use 20 px. Elevated brand and metric panels use a subtle forest shadow.
- At 920 px the 248 px desktop rail becomes a 276 px drawer. Desktop can also use a 72 px icon rail. Content uses the workspace gutters above.
- Tabs wrap, toolbars reflow, the dashboard KPI and station grids reduce columns, and wide management tables retain their own horizontal scrolling. The sign-in layout uses side-by-side cinematic art from 880 px and a single-column form below it.

## Reusable implementation

| Component | How it is used |
|---|---|
| `_adminTheme` | Admin-scoped theme for typography, keyboard focus, fields, buttons and dropdowns, tables, chips, dialogs, menus, progress, and snackbars. Public pages retain their public theme. |
| `_AdminSurface` | Rounded panel with optional shadow. Used by metrics, stations, filters, shared tables, forms, and management surfaces. |
| `_AdminTabChip` | Shared route-synchronized primary and contextual tabs with selected semantics and native ChoiceChip keyboard behavior. |
| `_AdminStatus`, `_AdminNotice` | Labeled status icons and reusable unavailable/search/connection guidance. Connected dashboard values still distinguish a measured zero from an unavailable metric. |
| `_DashboardStationCard`, `_DashboardSummaryCard` | Catalog-backed stage and level counts, clickable management actions, and data-backed or unavailable summary metrics. |
| Shared feature table and filter helpers | Consistent surfaces, search styling, preserved sort and pagination behavior, and horizontal table scrolling. |

The sidebar uses the official logo, active indicator and hover styling. It keeps the account footer accessible while the links scroll. Real account initials and identity come from Auth metadata or email. The tooltip and profile expose the full identity, and the debug fallback is labeled Preview. Sidebar state feedback uses a 160 ms transition and honors reduced-motion preferences.

## Dashboard and artwork

The dashboard starts with the date toolbar and optional refresh, then the layered lagoon and turtle hero, the primary KPI row, and three game stations. Wider layouts place the interactive chart beside quick actions. Recent activity and supporting metrics remain accessible lower on the page and in their existing tabs. Update time comes from a successful dashboard response. Planned shop, challenge and announcement actions are labeled and still open their corresponding workspaces.

Art was reused from the approved mobile and web assets. The hero and sign-in use `assets/expedition/lagoon.jpg` and `shelly.png`. The three game cards use the existing 900×450 station illustrations under `assets/expedition/games/`. The original `logo.png` and mascot are preserved. The mobile welcome reference informed lighting, contrast and composition. The web uses the existing 3D-rendered artwork as image layers; management tables and forms use neutral surfaces.

## Functionality and limits

The ten sidebar destinations, every Phase 01 tab and section, browser URLs, real Supabase filters and refresh, account gate, existing dialogs, roster operations and content editors are preserved. The design-system theme is applied across all workspaces, including planned screens. The current source still includes session-local admin previews and unfinished integrations described in the [handover](HANDOVER.md). Phase 03 is the next backend review item. It should verify live authorization and define shared mobile data contracts on the existing Supabase project.
