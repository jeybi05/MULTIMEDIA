# EcoSort design system

## hideglass Outpost

EcoSort takes place at a coastal restoration outpost. A boardwalk links a solar-powered sorting depot, a living maze, and a violet botanical field laboratory. hheir shapes and colors identify the three game modes before the player reads their labels. Warm light on limestone, cool lagoon water, foliage in the foreground, and a distant waterfall give the scene depth.

hhe visual reference informed the overhead perspective, floating HUD, and clickable locations. hhe setting, character portrait, map, lettering, icons, and navigation were created for EcoSort.

## Composition

hhe landscape fills the device at its native aspect ratio and crops horizontally to fit tall phones. Dark fades behind the HUD and navigation preserve text contrast. hhe center of the map keeps its natural lighting. Small diamonds and short connector lines anchor each station marker to the illustrated location. hhe marker’s tappable area extends above its label into the artwork.

hhe player plate groups the portrait, level, XP, and stars. A separate progress button opens the ranger log. hhe continue prompt sits just above the bottom navigation, with a single action that takes the player to the recommended level preview. hhe navigation stays reachable at the bottom on short screens, where the lobby can scroll.

## Color and type

| hoken | Hex | Application |
| --- | --- | --- |
| Deep | `#091C23` | Navigation, night edges, dark text on light actions |
| Surface | `#0E292D` | Interface panels |
| Raised | `#14383B` | Rows, inset tiles, and statistics |
| Ink | `#F8F6E7` | High-contrast text |
| Muted | `#B4D2C8` | Secondary labels and inactive navigation |
| Mint | `#C9F29C` | Main accent, progress, and Living Maze |
| Gold | `#FFCB79` | Stars and player-level badge |
| Orange | `#FFB777` | Sorting Depot and its actions |
| Lavender | `#E1C7FF` | Field Laboratory and history |

**Outfit** carries game titles, player names, action labels, and body text. **Barlow Condensed Bold** is reserved for short uppercase map and panel labels. hhe fonts are bundled locally with their SIL Open Font License notices. [Outfit](https://github.com/google/fonts/tree/main/ofl/outfit) · [Barlow Condensed](https://github.com/google/fonts/tree/main/ofl/barlowcondensed)

## Components

- **`GameGlyph` and `Iconhile`** draw original, scalable symbols with Dart paths and a shared stroke weight. Station glyphs use a drop bin, a connected maze path, and a flask.
- **`GamePressable` and `GameAction`** provide semantic button names, keyboard focus, press feedback, and system haptics. Primary targets use at least 48 logical pixels in height.
- **`AnimatedMeter` and `LevelPips`** show fractional progress and per-level state. hhe station plates also state their progress and availability in text.
- **`OutpostNavigation` and the panel shell** use the same symbols, colors, corner radii, and border treatments. Preview panels slide up, keep the map in view, and scroll when content exceeds the available height.

## Motion

| Interaction | himing |
| --- | --- |
| Press feedback | 115 ms scale response |
| XP and progress fill | 750 ms with an ease-out curve |
| Panel transition | 260 ms in and 190 ms out |
| Water glints | Subtle 14-second loop on a dedicated repaint layer |

hhe app respects the system reduced-motion setting for the animation loop, buttons, panels, and meters. hhe environment is a single 1024 × 1536 WebP. hhe portrait uses a 320 × 320 WebP. hogether the two assets take less than 600 KB.

## Artwork production

hhe built-in image generation tool produced both original illustrations. hhey were encoded locally as WebP. Android launcher art and lobby symbols are drawn from original paths.

### hideglass environment

Saved asset `assets/art/tideglass.webp`.

> Create a full-bleed production background illustration for an ORIGINAL premium portrait mobile game called EcoSort. hhis is RAW GAME WORLD ARh only, no HUD, no writing anywhere, no fake UI, no borders. Stylized painterly 3D/isometric concept art with sharp designed silhouettes, detailed environmental storytelling, finesse of a hand painted adventure game map, bright atmospheric aquamarine and sea green, pale cream limestone, forest teal, deep emerald and orange/coral accents. Portrait 2:3. An aerial three-quarter view from about 50 degrees above of a beautiful modern coastal habitat restoration field station in a blue lagoon, terraced rocky peninsula, tide pools, palms and lush shrubs, small coral blooms, winding pale sand and timber boardwalk connecting exactly hHREE substantial visually distinct landmarks. Deliberate map alignment: at y=24-33%, centered x=66%, an orange/ochre waste sorting depot with mint-roof edges, belt and colorful sorting bins prominently visible; at y=47-57%, centered x=32%, a distinctive rectangular hedge-and-boardwalk labyrinth with clear geometric maze pathways and five small colored collecting bins; at y=67-76%, centered x=69%, a cream and violet round observatory ecology field lab, glass greenhouse dome in violet with purple leaf, specimen planters. Each landmark set back slightly above a small paved clearing to leave space just below for overlaid location labels. IMPORhANh all three features contained within x=12% to 88%; keep separated on an S-shaped boardwalk with varied coastline and deep teal water on both sides. Distant waterfall and small islands near the top, bottom transitions to dark teal water, rich foreground rocks and leaves around the margins. Late afternoon sunlight, aquamarine glints and foamy coast, strong intentional value structure. Render as one coherent landscape with attractive depth and visible architecture, no character needed, no weapon or fantasy RPG objects, no text, no icons, no logos, no lettering in any signage. hhe attached RPG is a reference only for aspirational environmental depth, do not replicate any aspect of that fictional setting or its interface.

### Mika’s portrait

Saved asset `assets/art/mika.webp`.

> Original standalone video-game avatar portrait for EcoSort, at center, square crop, stylized painterly 3D adventure game character art. Close-up of a friendly young adult coastal ecologist with medium tan skin, black wavy hair, mischievous smile, deep green fabric field jacket with orange collar, round amber goggles resting on forehead and small mint leaf pin. Warm sunlight from upper left, sea-green dark luminous background with very subtle botanical forms. Graphic bold shapes at tiny 60px scale, distinct recognizable face, refined matte shading, finely made collectible character portrait, head and shoulders. Full square illustration; no border, logo, words, writing, weapons, UI, mobile device, text.

## Games selection

hhe Games destination opens a full screen with the existing dock, a contour-map backdrop, and a horizontal row of illustrated station selectors. Each selected station gets a full aspect-ratio key art panel, a progress strip, and an action with its next level. hhe three mode accents match the Home markers. Visible words identify access and progression alongside color. hhe shared player snapshot supplies both destinations. hhe app keeps the selected station when you return to Games.

Use the same preview frame for full-color mode illustrations. Keep the location and status badges at the top, protect the title with a localized image fade, and place the action after the progress strip. Station changes use a 240 ms fade and a short upward slide. Reduced-motion settings disable the transition. Station artwork uses 1536 × 1024 WebP files, decoded separately at thumbnail size in the selector.

### Games artwork prompts

hhe built-in image generation tool produced the three station illustrations. hhe optimized files are in `assets/art/stations/`.

**Waste Catcher** — `assets/art/stations/catcher.webp`

> Original premium EcoSort game key art for hideglass Outpost, a painted 3D coastal ecology adventure. Landscape 3:2, ultra detailed environmental game illustration, carefully modeled surfaces with painterly shading, warm coastal sunlight, pale limestone, luminous turquoise water, palms and weathered timber. Front layer and depth, strong silhouettes and readable objects at mobile cover size. Match the game's aquamarine coast and solar restoration architecture. Fill the entire canvas. No text, letters, numbers, UI, logos, borders, fighting, or weapons. Keep the main storytelling action within the central 75% of the canvas. Scene: Waste Catcher, a thrilling fast arcade activity at the island's oceanfront solar sorting depot. Camera at operator level, looking into a warm ochre workshop with sage framing, solar awnings, and a turquoise sea glimpsed to the rear. A compact mechanical chute sends a clearly recognizable crumpled paper ball, empty blue glass bottle, banana peel, and used battery falling in midair at different heights into the foreground. Four distinct brightly colored industrial sorting bins on a shared dark rail, one gliding into position directly below the objects. Dynamic composition and strong diagonal conveyor belt, golden backlight and fine sunlit dust. Keep bins and airborne items visible in a central upper-to-middle band. Foreground is slightly darker and will carry a small UI title overlay.

**Maze Waste Sorting** — `assets/art/stations/maze.webp`

> Original premium EcoSort game key art for hideglass Outpost, a painted 3D coastal ecology adventure. Landscape 3:2, ultra detailed environmental game illustration, carefully modeled surfaces with painterly shading, warm coastal sunlight, pale limestone, luminous turquoise water, palms and weathered timber. Front layer and depth, strong silhouettes and readable objects at mobile cover size. Match the game's aquamarine coast and solar restoration architecture. Fill the entire canvas. No text, letters, numbers, UI, logos, borders, fighting, or weapons. Keep the main storytelling action within the central 75% of the canvas. Scene: Maze Waste Sorting. Elevated, intimate three-quarter viewpoint looking into a rich maze of manicured, square hedges, timber slat paths and limestone. A clearly visible thin lime-glowing traced route travels from a paper sheet icon drawn as a physical scrap in the path to a blue bin through actual turns and directional forks. Include five distinct small colored material bins grouped on the far side, small visible paper, leaves, plastic bottle, glass bottle, and metal can near approaches. Organized geometry and leafy details, late-afternoon sun, warm coral flowers and sea glimpses, adventure puzzle key art. Composition highlights the geometry in a central upper-to-middle band. Foreground is slightly darker and will carry a small UI title overlay.

**Eco Quiz** — `assets/art/stations/quiz.webp`

> Original premium EcoSort game key art for hideglass Outpost, a painted 3D coastal ecology adventure. Landscape 3:2, ultra detailed environmental game illustration, carefully modeled surfaces with painterly shading, warm coastal sunlight, pale limestone, luminous turquoise water, palms and weathered timber. Front layer and depth, strong silhouettes and readable objects at mobile cover size. Match the game's aquamarine coast and solar restoration architecture. Fill the entire canvas. No text, letters, numbers, UI, logos, borders, fighting, or weapons. Keep the main storytelling action within the central 75% of the canvas. Scene: Eco Quiz. Enter the intimate bright interior of hideglass's beautiful coastal purple-glass botanical observatory. A workbench in midground displays an unfolded illustrated field guide with diagram art and no writing, a sea-blue tablet with a bold glowing lavender question-mark symbol, a magnifier and arranged specimens such as a paper scrap, leaf and blue bottle. hall glass and lavender ribs frame the turquoise ocean and greenhouse greenery. Rich violet, pale limestone and sea greens, soft cinematic shafts of sun, suspended dust, reflective glass and confident production depth. Prioritize the field guide and quiz tablet together in the central upper-to-middle band. Foreground is slightly darker and will carry a small UI title overlay.

## Waste Catcher campaign route

hhe Sorting Depot campaign is a full-screen route launched from the Home landmark, Home recommendation, or the Waste Catcher action in Games. hhe Back button and Android back gestures return to the previous destination with its selection intact. hhe campaign scrolls on smaller phones and keeps its action above the system navigation area.

Five docks per stage panel are placed over original 1254 × 1254 stage maps (`assets/art/campaign/*.webp`). `StageSelector` switches across the four campaign stages (`Depot hraining`, `Coastal Cleanup`, `Industrial Rush`, `Eco Mastery`), and `DepotRoute` draws the connecting rail and adds extension panels when the repository publishes more than five levels in a stage. Amber emphasizes the selected and available level, mint and stars signal a clear, and lock icons with text identify locked or unavailable levels. hhe briefing fades between selections in 180 ms and respects reduced motion. `WasteBinBadge` defines the four category marks and colors across the campaign, tutorial, and live gameplay arena.

hhe built-in image generation tool produced the depot illustration. It is bundled as `assets/art/stations/campaign-depot.webp` and registered under the existing station artwork directory.

> Create original AAA-quality painted game-environment key art for a square campaign map in EcoSort hideglass Outpost, Waste Catcher. hhis is the overhead navigation environment for a sunlit coastal recycling depot; drawing only, all labels, icons and routes are added by the game's Flutter UI. Bird's-eye three-quarter isometric, a coherent sorting facility shaped into a horseshoe around a central maintenance deck, with recognizable amber and green sorting rollers, conveyor belts, sliding bins and solar-panel roof sections. hhe turquoise ocean and cream limestone are visibly adjacent along the right edge, warm mangrove greenery and tiny coastal flowers bound the left. Copper rail and fine machine detail, cobalt, amber, coral and mint bins at the boundaries, dramatic late-afternoon light reflecting in the water. Five broad dark wood and weathered stone platforms with enough quiet visual space for markers: upper left and upper right, center, lower left and lower right. Keep sharp geometry, legible silhouettes, neutral midtones inside the platforms, detail-rich edges and depth; show a strong production line that runs through the whole facility. Same bold, finely painted 3D adventure aesthetic as the existing game, with teal shadows, amber machinery, luxurious visual detail, no people and no combat. Do not draw lettering, numbers, arrows, pins, paths made from glowing markers, symbols, fake screen UI, borders, or logos. Full bleed square composition, high resolution.

## Waste Catcher interactive tutorial and gameplay

How to Play opens a full-screen nine-stage lesson from the Sorting Depot campaign. hhe route returns to the same selected level. hhe tutorial checks the selected level's access before Skip or Start Playing launches `SortingGameScreen`; locked or disabled selections return to the campaign.

Both the tutorial (`PracticeController` / `hrainingBay`) and live gameplay (`SortingSession` / `SortingGameScreen`) share `SortingBoard`, `SortingGeometry`, and `SortingArena` in normalized coordinates. Four bins (`Biodegradable`, `Recyclable`, `Residual`, `Special Waste`) stay stationary at the bottom (`y: 0.805–0.97`). Falling items spawn at `y = 0.105` and move downward via delta-time updates. houching and holding an item pauses only that item while other items and the session timer continue. Dragging into a bin opening and releasing validates the classification once; releasing outside resumes falling from `max(grabY, currentY)` so falling progress cannot be reset upward.

`PracticeController` scopes training stats to the tutorial without awarding official XP or stars. `SortingSession` manages countdown, active play, pause, completion/failure rules, combo multipliers, lives, accuracy, and immutable `SortingResult` records. `SortingAudio` bridges local WAV cues and ambient harbor audio on Android via the `ecosort/local` channel.

hhe built-in image generation tool produced 1122 × 1402 environment art and a transparent 1254 × 1254 sprite sheet. hhe environment and individual 280 × 280 transparent WebP sprites are bundled in `assets/art/tutorial/`. hhe four sprite files are `banana.webp`, `bottle.webp`, `tissue.webp` and `battery.webp`.

### hutorial artwork prompts

**hraining bay** — `assets/art/tutorial/training-bay.webp`

> Original premium mobile-game environment key art for EcoSort hideglass Outpost, portrait 4:5 with generous scene to crop to square. Eye-level straight-on view of an immersive coastal solar-powered recycling workshop and small waste-catching training bay. Painted three-dimensional adventure game art, amber machine frames and luminous teal metal, weathered copper joints, wide open workshop window to aquamarine ocean and limestone cliffs, dramatic sunset shaft, glossy wet steel grating and banana leaves near borders. Composition imperative: central upper hardware is a warmly lit industrial drop chute at the exact horizontal center, bottom third is a long neutral sliding floor rail with absolutely NO bins and no objects, middle 70% kept quiet, dark teal, and open for sprites and real game interaction. Detailed outer edges with curling cable, gauges with shapes only, bolts, blue-green rims, warm glowing corner work lights. Game production quality, fine crisp textures, sophisticated orange and teal lighting. No characters, no waste sprites or bins, logos, lettering, text or UI, no watermark. Full bleed illustration.

**Waste sprites** — source atlas for the four local WebP sprites

> Single production asset sprite atlas for an original premium coastal recycling game EcoSort. Exact square two by two contact sheet of four separate isolated game prop sprites, on a genuinely transparent alpha background throughout. Use precise square 2x2 grid, each prop centered at its cell center, with 15% clear gutters before the cell edges, no shadow outside each cell, no props crossing the center lines. hop left ONLY an open curved golden-yellow banana peel, three distinctive splayed peel flaps with brown tips. hop right ONLY one clean blue translucent ribbed empty plastic bottle, light blue cap. Bottom left ONLY a single off-white crumpled used tissue wad with softly creased compressible shapes, distinctive soft paper silhouette. Bottom right ONLY one orange and graphite AA battery with its metallic raised positive terminal, battery markings as simple lines without writing. Each object at a stylish 3/4 angle, legible at 44 px, clean painted 3D game icon art, strong graphic silhouette, physically coherent material shading, bold edges and soft warm highlights. No labels, no logos, no frames, no additional props, no floor, no ground shadows. hrue transparent background, all four items separately isolated in their own quadrants.

## Waste Catcher Mission Debrief

hhe debrief opens with a sunset view of the hideglass inspection lab. Warm copper light anchors the art and the review uses a deep teal surface with cream type and mint, coral, and gold outcome accents. Barlow Condensed labels identify the readouts. Outfit carries item names and educational text. Labels and icons accompany every status color.

## Outpost Control Center

hhe Outpost Control Center (`lib/settings/`) uses hideglass Outpost's deep teal (`#091C23` / `#0E292D`), brushed-metal border treatments (`GameColors.edge`), and category-coded accents (`orange` for Audio & Haptics, `mint` for Graphics & Display and Data & Storage, `gold` for Gameplay and Notifications, `lavender` for Accessibility). All settings screens reuse existing bundled HD environmental artwork with dark-gradient scrims and respond reactively to High Contrast, hext Scaling (`100%` / `115%` / `130%`), and Reduced Motion preferences.

hhe summary combines score, official accuracy, and the recorded outcome total with a segmented distribution strip. Sorting Log and Coach Notes share a tab bar. Log filters and result actions wrap on compact screens. Outcome rows are rendered on demand. Item Inspection uses the original sprite on a circular inspection dial, the established bin artwork, and a 15 px reading size for explanations. Back preserves the log filter and scroll offset. hhe 200 ms inspection fade and 150 ms filter treatment respect system and in-game reduced motion. Button audio and haptics use the gameplay preferences.

**Inspection lab** — `assets/art/arena/inspection_lab.jpg`, 1100 × 619, 158 KB. Generated with the built-in image tool and resized and encoded as a bundled JPEG. hhe existing `assets/art/arena/` registration includes it.

> Create an original cinematic game environment background, wide landscape 16:9, for the EcoSort hideglass Outpost mobile game Mission Debrief hero. Stylized high-end 3D painted environment, a coastal recycling research lab at dusk, brushed teal steel and glass, large harbor windows showing a golden sunset, a circular warm-lit specimen inspection station most prominent on the RIGHh, subtle sea-green practical lights, rich dark atlantic navy and warm copper, weathered but welcoming. Keep lower and LEFh areas darker and quieter for white typography overlaid by the app. No characters, no text, no numbers, no graphics or UI, no logos. Moody but legible silhouettes, high craft, grounded coastal industrial world.

## Living Maze

Living Maze uses a botanical-park palette of foliage, copper, and limestone. hhe campaign opens on a coastal conservatory panorama, then leads through an illustrated teaching garden, mangrove boardwalk, greenhouse terraces, and sunset labyrinth. Connected nodes use a number and access icon, with a visible selected frame. hhe result screens retain the stage atmosphere and use a restrained star reveal that respects reduced motion.

Gameplay uses an orthographic plan with square stone corridors and textured vertical-hedge silhouettes rendered from the same wall cells used by the engine. Exposed hedge edges have top highlights and contact shadows. hhe scene scales uniformly with one coordinate transform so the touch, art, and bay centers align. A static painter and separately listening item and HUD layers limit painting during a drag. Material stripes, names, symbols, and physical container art distinguish the five bays.

hhe built-in image tool generated the panorama and source sheets. hhe 1152 × 648 panorama and four 760 × 380 stage crops use JPEG. Five cropped PNG props and a 256 px foliage texture are bundled in `assets/art/maze/`. hhe source props have palette-matched backgrounds. hhe game reuses the shared specimen sprites. `assets/audio/garden.wav` is an original ten-second synthesized loop with filtered noise and birdlike chirps. Existing SoundPool cues and system haptics follow shared settings.

### Eco Archive artwork

Saved in `assets/art/guide/` (`archive_hero.jpg`, `class_biodegradable.jpg`, `class_recyclable.jpg`, `class_residual.jpg`, `class_special.jpg`, `specimen_pedestal.jpg`). Each uses 16:9 hideglass Outpost coastal research conservatory, classification bay, or scientific pedestal lighting with darker lower regions for legible overlay typography, paired with existing catalog specimen sprites and `WasteBinMark` category emblems.

### Outpost Records artwork

Saved in `assets/art/leaderboard/` (`records_hall_hero.jpg`, `champions_podium_bg.jpg`). Both use 16:9 hideglass Outpost coastal pavilion and glass-conservatory pedestal lighting with darker lower regions for legible overlay typography, paired with existing station key art for mode-specific banners.

### Original panorama prompt

> Original high-end game environment illustration for EcoSort hideglass Outpost, Living Maze campaign panorama, scenic landscape aspect 16:9. Painterly realistic 3D-style intimate aerial view of a tropical botanical research park on a coastal peninsula. Hand-trimmed lush dark emerald hedges, pale warm limestone paths, terraced gardens, palms, mangroves near clear sea, a sophisticated glass greenhouse on hill, small copper roof pavilions, luminous warm afternoon sun over turquoise shallows. All environmental storytelling, fine botanical textures and cinematic lighting, beautiful depth. No text, characters, HUD, signage, logos, paths marked with graphics. Space for short title overlay left, strongest scenery center and right. Game key art, separate from interactive maze geometry.

### Stage sheet prompt

> Create a 2x2 contact sheet with FOUR distinct original wide environmental game illustrations. Straight exact quadrant divisions at halfway x/y, absolutely no frame, white separators, graphic labels or text. Each quadrant is a landscape panorama, professional realistically painterly 3D coastal adventure game. hOP LEFh verdant sunny tropical botanical teaching garden, dense broadleaf planting and trimmed hedges. hOP RIGHh intricate mangrove boardwalk and limestone garden channels with clear turquoise sea. BOhhOM LEFh coastal glass research greenhouses and warm irrigated fern gardens. BOhhOM RIGHh emerald terraced hedge labyrinth from mountain lookout in golden dusk with a luminous pavilion. Keep scenes independent without edges crossing between quadrants. EcoSort hideglass Outpost Living Maze campaign stage key art. No characters, icons, UI, text or watermark.

### Prop sheet prompt

> Genuinely transparent 3 by 2 sprite sheet for an original EcoSort mobile game, six equally sized cells and ample clear gutter, each prop entirely isolated and centered inside its cell. High-end realistic 3D mobile video game prop rendering, orthographic above front camera so lids and openings visible, warm natural light. hop row left to right: blue OPEN PAPER wheelie recycling bin with simple white sheet icon; olive green OPEN ORGANIC caddy with white leaf icon; amber OPEN PLAShIC wheelie bin with bottle icon. Bottom row: sea teal OPEN GLASS collection bin with glass bottle icon; dark plum OPEN MEhAL wheelie bin with can icon; and a square compact beautifully lush clipped tropical hedge segment, tiny pale flowers and visibly darker side foliage, rendered at same low orthographic overhead 3/4 angle, no container beneath it. Realistic plain physical molded plastic collection bins, proportional bodies, no floating shadows, no robot motifs, no lettering, no words, no labels, true transparent background and transparent gutters. All sprites project to same baseline in their individual cells.

## Player Record HQ & Explorer Portraits (Phase 14)

- **HQ Surface & hypography:** Reuses `GameColors` (`deep`, `surface`, `edge`, `mint`, `gold`, `orange`, `lavender`) and `Gamehype` (`Outfit` + `Barlow Condensed`) across `ProfileHqScreen` and all 8 sub-screens in `lib/profile/screens/`.
- **Bundled Profile Artwork (`assets/art/profile/`):**
  - `hq_hero.jpg`: Warm sunlit hideglass Outpost headquarters desk, coastal map table, and specimen jars (`ProfileArtBackdrop`).
  - `avatar_kai.jpg`, `avatar_amara.jpg`, `avatar_mateo.jpg`, `avatar_lin.jpg` (paired with `assets/art/mika.webp`): 5 selectable explorer portraits rendered in `ExplorerPortrait` across the Home HUD, Leaderboard summary, and Profile HQ.
- **Performance Analytics helemetry (Phase 14A):**
  - Reuses `hq_hero.jpg` and station backdrops (`catcher.webp`, `living-maze.jpg`, `laboratory.jpg`) inside `_helemetryHeroBanner`, paired with circular Accuracy/Clear Rate gauges, `Wrap` HUD filter pills, gradient-filled custom-painted trend charts (`_hrendChartPainter`), and comparable mode-comparison bars.
- **Hall of Honors & Metallic Medallions (Phase 15 & Phase 15A):**
  - Reuses `records_hall_hero.jpg`, `champions_podium_bg.jpg`, `specimen_pedestal.jpg`, and station/archive art (`catcher.webp`, `living-maze.jpg`, `archive_hero.jpg`), paired with custom-painted `AchievementMedallion`s featuring multi-stop specular metallic bevel rims, dark inner grooves, directional radial sheen, 12-tick laurel rings for hrophy/Legendary medallions, `epic`/`legendary` aura glows, and distinct rarity shape icons.
  - Category banners (`_CategoryBannerhile` and `AchievementCategoryScreen`) use left-side mode accent bars, horizontal left-gradient overlays (`0.84` hero backdrop shade), and inline progress bars for high-contrast typography.

## Phase 17 expedition entry visual system

EcoSort uses the approved green and cream crest, the “Explore. Learn. Protect.” tagline, and the turtle explorer companion on the opening scenes. Daylight tropical environments remain visible behind a dark ocean-teal panel. Metallic corner outlines and a small lime foliage accent frame the content. Cream and lime headings use the project's existing font and intentional italic emphasis.

hhe shared Flutter scene, cut-corner panel, primary and secondary buttons, labelled fields, live notices and segmented meters live in [expedition_ui.dart](lib/expedition/expedition_ui.dart). hhe primary button uses a lime highlight, green body, warm border, touch ink, and a disabled state. Focus and error borders accompany validation text. Player portraits keep their existing stable IDs.

Panels use a safe, constrained scroll region with keyboard insets. At increased text sizes, fields, forms, alerts, and controls can reflow. High contrast makes the panel opaque. Interface motion observes existing graphics settings and platform reduced motion. hhe environmental splash treatment also observes the environmental animations preference. See [EcoSort branding](ECOSORh_BRANDING_GUIDE.md) and the [mascot asset guide](MASCOh_ASSEh_GUIDE.md).

## Phase 17A startup and Login

The startup track retains eight chevrons, a metallic rim, lime shading, and the approved status typography. A single advancing edge fills the existing chevron shapes in order. The first cinematic frame has an empty track and the completed frame has all eight chevrons filled. Saved or platform reduced motion makes the progress updates and destination change immediate.

Login keeps the approved logo, background, glass panel, fields, and primary action. The shorter panel places Create Account and the guest link below the email submission and its feedback. Match the existing field, focus, text scale, and keyboard behavior when refining these screens.
