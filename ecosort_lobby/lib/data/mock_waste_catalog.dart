import '../models/maze_material.dart';
import '../models/level_definition.dart';
import '../models/waste_item.dart';
import 'waste_item_repository.dart';

const defaultWasteItemRepository = LocalWasteItemRepository(wasteCatalog);

// Demonstration items are classified for the fictional depot's accepted streams.
const wasteCatalog = <WasteItemDefinition>[
  WasteItemDefinition(
    "banana",
    "Banana peel",
    WasteClassification.biodegradable,
    "Banana peels can break down with other compostable food scraps.",
    assetOverride: 'assets/art/tutorial/banana.webp',
    recognitionTip: "Soft fruit peel with no plastic sticker or wrapper.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "bottle",
    "Clean plastic beverage bottle",
    WasteClassification.recyclable,
    "This rigid beverage bottle can be recovered when the local program accepts its plastic type and it is empty and clean.",
    assetOverride: 'assets/art/tutorial/bottle.webp',
    recognitionTip:
        "Clear or tinted rigid drink bottle; empty liquids before sorting.",
    mazeMaterial: MazeMaterial.plastic,
  ),
  WasteItemDefinition(
    "tissue",
    "Used tissue",
    WasteClassification.residual,
    "Used tissues contain moisture and other residues that can contaminate clean paper recycling. This depot collects them with residual waste.",
    assetOverride: 'assets/art/tutorial/tissue.webp',
    recognitionTip:
        "Soft soiled paper hygiene item — cannot enter clean paper recycling.",
  ),
  WasteItemDefinition(
    "battery",
    "Used battery",
    WasteClassification.special,
    "Batteries can short-circuit in mixed waste, and some can start fires. This depot collects them separately by battery type.",
    assetOverride: 'assets/art/tutorial/battery.webp',
    recognitionTip: "Cylindrical or button cell power source.",
    handlingPrecaution: "Avoid crushing or puncturing batteries. If a battery is damaged, ask the manufacturer or local waste service how to handle it.",
    disposalMethod: "Check the battery type and use a designated local service that accepts it.",
  ),
  WasteItemDefinition(
    "apple",
    "Apple core",
    WasteClassification.biodegradable,
    "Compost apple cores with other food scraps.",
    recognitionTip:
        "Look for the seed pocket and stem left after eating the fruit.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "orange",
    "Orange peel",
    WasteClassification.biodegradable,
    "Citrus peel is organic and breaks down during composting.",
    recognitionTip: "The thick, dimpled citrus skin is an organic fruit scrap.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "vegetables",
    "Vegetable scraps",
    WasteClassification.biodegradable,
    "Vegetable trimmings can go into compost collection.",
    recognitionTip:
        "Look for leaves, stems, and peelings separated from packaging.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "leaf",
    "Dry leaf",
    WasteClassification.biodegradable,
    "Dry leaves supply carbon in a compost mix.",
    recognitionTip:
        "A dry, crisp leaf has visible veins and no plastic coating.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "grass",
    "Grass clippings",
    WasteClassification.biodegradable,
    "Small amounts of untreated grass clippings can be composted.",
    difficulty: 2,
    recognitionTip: "The thin, cut blades identify untreated lawn trimmings.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "eggshell",
    "Eggshells",
    WasteClassification.biodegradable,
    "Crushed eggshells can be included in many food-scrap compost systems.",
    difficulty: 2,
    recognitionTip:
        "Hard, brittle shell fragments may have a thin membrane inside.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "rind",
    "Watermelon rind",
    WasteClassification.biodegradable,
    "Chop fruit rinds for easier composting.",
    difficulty: 2,
    recognitionTip:
        "The firm green shell and pale underside are parts of the fruit.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "tea",
    "Loose used tea leaves",
    WasteClassification.biodegradable,
    "Compost the leaves separately from any plastic-lined bag.",
    difficulty: 3,
    recognitionTip:
        "Look for loose wet leaves separated from the bag, staple, and tag.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "branch",
    "Small plant cutting",
    WasteClassification.biodegradable,
    "Use the accepted green-waste stream for untreated plant trimmings.",
    difficulty: 3,
    recognitionTip: "A woody stem with cut ends or leaves is a plant trimming.",
    mazeMaterial: MazeMaterial.organic,
  ),
  WasteItemDefinition(
    "aluminum",
    "Clean aluminum can",
    WasteClassification.recyclable,
    "Empty, rinse and send the can to accepted metal recycling.",
    recognitionTip:
        "A lightweight drink can usually has a pull tab and a thin metal wall.",
    mazeMaterial: MazeMaterial.metal,
  ),
  WasteItemDefinition(
    "cardboard",
    "Clean cardboard box",
    WasteClassification.recyclable,
    "Keep clean cardboard dry and flatten it for collection.",
    recognitionTip:
        "Corrugated cardboard often shows a wavy middle layer along its edge.",
    mazeMaterial: MazeMaterial.paper,
  ),
  WasteItemDefinition(
    "newspaper",
    "Clean newspaper",
    WasteClassification.recyclable,
    "Clean, dry newspaper can enter paper recycling.",
    recognitionTip: "Look for dry printed newsprint without greasy stains.",
    mazeMaterial: MazeMaterial.paper,
  ),
  WasteItemDefinition(
    "office-paper",
    "Clean office paper",
    WasteClassification.recyclable,
    "Keep clean paper separate from food and liquids.",
    recognitionTip:
        "Look for dry sheets without food stains or plastic lamination.",
    mazeMaterial: MazeMaterial.paper,
  ),
  WasteItemDefinition(
    "glass-bottle",
    "Clean glass beverage bottle",
    WasteClassification.recyclable,
    "Separate clean bottles where the local glass program accepts them.",
    difficulty: 2,
    handlingPrecaution: "Handle carefully; keep intact and do not mix broken shards with loose paper.",
    recognitionTip:
        "A rigid, heavy, transparent bottle and narrow neck are useful clues.",
    mazeMaterial: MazeMaterial.glass,
  ),
  WasteItemDefinition(
    "jar",
    "Clean glass jar",
    WasteClassification.recyclable,
    "Empty and rinse the jar. Follow local lid guidance.",
    difficulty: 2,
    recognitionTip: "Look for thick glass, a wide mouth, and a removable lid.",
    mazeMaterial: MazeMaterial.glass,
  ),
  WasteItemDefinition(
    "steel",
    "Clean steel food can",
    WasteClassification.recyclable,
    "Empty the can for accepted metal collection. Avoid sharp edges.",
    difficulty: 2,
    handlingPrecaution: "Watch for sharp lid edges when rinsing and sorting.",
    recognitionTip: "A food can often has a rigid ribbed wall and a removable or pull-tab lid.",
    mazeMaterial: MazeMaterial.metal,
  ),
  WasteItemDefinition(
    "rigid-tub",
    "Accepted clean rigid tub",
    WasteClassification.recyclable,
    "This clean rigid container is accepted by the depot recycling program.",
    difficulty: 3,
    recognitionTip: "The tub holds its shape. Confirm that the material is accepted locally.",
    mazeMaterial: MazeMaterial.plastic,
  ),
  WasteItemDefinition(
    "paper-bag",
    "Clean kraft paper bag",
    WasteClassification.recyclable,
    "A clean uncoated paper bag can join the paper stream.",
    difficulty: 3,
    recognitionTip:
        "Check that the bag is dry and has no wax or plastic lining.",
    mazeMaterial: MazeMaterial.paper,
  ),
  WasteItemDefinition(
    "diaper",
    "Used disposable diaper",
    WasteClassification.residual,
    "Used diapers contain absorbent layers and bodily waste, which make them unsuitable for this depot’s recycling or compost streams.",
    recognitionTip: "Look for a padded absorbent core and fastening tabs.",
  ),
  WasteItemDefinition(
    "wrapper",
    "Non-recyclable snack wrapper",
    WasteClassification.residual,
    "Mixed thin layers cannot be separated by the depot recycling stream.",
    recognitionTip: "A crinkly snack wrapper may have a glossy outer layer and shiny lining.",
  ),
  WasteItemDefinition(
    "dirty-pouch",
    "Greasy plastic pouch",
    WasteClassification.residual,
    "The food-soiled film is unsuitable for the depot recycling stream.",
    recognitionTip:
        "Look for streaks of grease or food on the flexible plastic.",
  ),
  WasteItemDefinition(
    "pad",
    "Used sanitary pad",
    WasteClassification.residual,
    "Used sanitary pads contain absorbent layers and bodily waste. This depot collects them with residual waste.",
    recognitionTip:
        "Look for a soft absorbent core with a backing or adhesive strip.",
  ),
  WasteItemDefinition(
    "sachet",
    "Laminated sachet",
    WasteClassification.residual,
    "The depot cannot separate the bonded layers in this sachet.",
    difficulty: 2,
    recognitionTip: "Small tear-open packets often have multiple fused layers.",
  ),
  WasteItemDefinition(
    "mask",
    "Used household face mask",
    WasteClassification.residual,
    "A used disposable mask combines filter fabric, elastic, and sometimes a nose strip that this depot cannot recycle together.",
    difficulty: 2,
    recognitionTip: "Pleated filter fabric and elastic ear loops identify this disposable mask.",
  ),
  WasteItemDefinition(
    "foil-pouch",
    "Non-recyclable multilayer pouch",
    WasteClassification.residual,
    "An apparent foil surface does not make bonded packaging metal recycling.",
    difficulty: 2,
    recognitionTip:
        "Look for sealed edges and a flexible, shiny lining bonded to plastic.",
  ),
  WasteItemDefinition(
    "cup",
    "Greasy lined paper cup",
    WasteClassification.residual,
    "Food residue and the lining make this cup unsuitable for the depot paper stream.",
    difficulty: 3,
    recognitionTip: "A slick inner coating and oily stains distinguish this cup from clean paper.",
  ),
  WasteItemDefinition(
    "foam",
    "Food-soiled foam tray",
    WasteClassification.residual,
    "This dirty foam tray is outside the accepted depot recycling stream.",
    difficulty: 3,
    recognitionTip:
        "Look for a light, rigid tray with a foam texture and food residue.",
  ),
  WasteItemDefinition(
    "phone",
    "Discarded mobile phone",
    WasteClassification.special,
    "Phones contain electronic parts and a battery that need a separate electronics collection stream.",
    recognitionTip: "A display, charging port, and battery enclosure are electronics clues.",
  ),
  WasteItemDefinition(
    "tube",
    "Used fluorescent tube",
    WasteClassification.special,
    "Keep intact and take it to designated lamp collection.",
    handlingPrecaution:
        "Do not break; fluorescent lamps contain trace mercury vapor.",
    recognitionTip: "The long glass tube has electrical pins at its ends.",
    disposalMethod: "Ask your local lamp collection service whether it accepts fluorescent tubes.",
  ),
  WasteItemDefinition(
    "cable",
    "Discarded charger cable",
    WasteClassification.special,
    "A charger cable contains metal conductors inside plastic insulation. Electronics collection can recover the metal.",
    recognitionTip: "A flexible insulated cord with a charging connector at one or both ends.",
  ),
  WasteItemDefinition(
    "power-bank",
    "Damaged power bank",
    WasteClassification.special,
    "A power bank contains a rechargeable battery that can ignite if damaged. Use a collection service that accepts damaged devices.",
    handlingPrecaution: "Avoid charging, opening, or squeezing a damaged power bank. Contact the manufacturer or local hazardous waste service for handling instructions.",
    recognitionTip: "Look for charging ports and a battery casing. Bulging can indicate damage.",
    disposalMethod: "Ask a local hazardous waste or electronics service that specifically accepts damaged rechargeable batteries.",
  ),
  WasteItemDefinition(
    "circuit",
    "Discarded circuit board",
    WasteClassification.special,
    "Separate circuit boards for electronics recovery.",
    difficulty: 2,
    recognitionTip:
        "A rigid board with metallic traces and attached electronic parts.",
  ),
  WasteItemDefinition(
    "charger",
    "Discarded wall charger",
    WasteClassification.special,
    "Chargers belong in this depot’s electronics collection stream.",
    difficulty: 2,
    recognitionTip:
        "Look for wall prongs and a charging port on a small power adapter.",
  ),
  WasteItemDefinition(
    "bulb",
    "Used compact fluorescent lamp",
    WasteClassification.special,
    "Keep fluorescent lamps intact for designated collection.",
    difficulty: 2,
    handlingPrecaution:
        "Store in a protective box or sleeve so the glass coil stays intact.",
    recognitionTip:
        "A compact fluorescent lamp often has a folded or coiled glass tube.",
    disposalMethod:
        "Use a local collection service that accepts fluorescent lamps.",
  ),
  WasteItemDefinition(
    "remote",
    "Broken electronic remote",
    WasteClassification.special,
    "Use the electronics stream and handle any removable battery separately.",
    difficulty: 3,
    recognitionTip:
        "Buttons plus a battery compartment identify a remote as electronics.",
  ),
  WasteItemDefinition(
    "chemical",
    "Household chemical container with residue",
    WasteClassification.special,
    "Follow its label and local household hazardous waste collection instructions.",
    difficulty: 3,
    handlingPrecaution: "Keep the product in its original labeled container. Follow local hazardous waste guidance and avoid mixing chemicals or pouring them into drains.",
    recognitionTip:
        "Look for the original product label, hazard symbols, or residue.",
    disposalMethod: "Follow the product label and contact your local household hazardous waste service for drop-off instructions.",
  ),
];
