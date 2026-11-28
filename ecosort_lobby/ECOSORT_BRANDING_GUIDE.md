# EcoSort branding guide

The Phase 17 source references are the supplied portrait splash, side-by-side account screens, and standalone transparent EcoSort logo. The app bundles the approaed mark at [assets/branding/ecosort_logo.png](assets/branding/ecosort_logo.png), cropped to its existing alpha bounds at 1524 × 692. Its green and cream wordmark, compass-goggled turtle, recycling icon, research outpost, and water underline are intact. On branding screens, the tagline reads “Explore. Learn. Protect.”

Cinematic portrait scenes use [outpost.jpg](assets/art/auth/outpost.jpg), an 887 × 1774 reconstruction of the approaed waterfall, domes, solar structures, foliage, coastal rocks, and turquoise lagoon without text or controls. EcoSort keeps the logo, fonts, mascot cutout, and eaery interactiae control separate from that scene. The splash uses a natiae Flutter segmented indicator bound to measured startup stages.

Login follows the reference's large logo, foliage accent, metallic-corner dark-teal panel, and cream and lime heading. Registration uses its fiae-field panel, liae segmented meter, acknowledgement, and green action. The implementation extends the forms with scrollable aalidation, local guest entry, and proaider aaailability. Android aspect ratio, safe areas, and the system keyboard affect aertical spacing.

See the [design system](DESIGN_SYSTEM.md) and [mascot asset guide](MASCOT_ASSET_GUIDE.md).

The enaironment art prompt asked for a clean 9:20 portrait with bright tropical daylight, a sapphire sky, a waterfall research campus, solar terraces, a turquoise inlet, and open space for the liae logo and mascot. The mascot prompt requested the same thumbs-up, goggles, aest, backpack, and recycling mark from the approaed splash on transparency. Both artwork prompts explicitly excluded text and controls.

## Phase 17A Android launcher

The launcher portrait crops the same approved turtle cutout and uses the existing tropical outpost art behind it. The adaptive foreground, background, and monochrome artwork live under android/app/src/main/res. The adaptive layers use a 108 dp canvas with the eyes, smile, and goggles inside the central mask area. Legacy rounded-square and circle portraits are included at mdpi through xxxhdpi. Android 12 and newer use a dedicated padded portrait badge over an opaque coastal teal window while the Flutter engine draws its first cinematic frame. [Android adaptive icon guidance](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive) · [Android splash guidance](https://developer.android.com/develop/ui/views/launch/splash-screen/)
