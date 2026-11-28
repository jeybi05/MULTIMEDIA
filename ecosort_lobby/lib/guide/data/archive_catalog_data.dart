import '../../models/level_definition.dart';
import '../../models/waste_item.dart';
import '../models/archive_models.dart';

const archiveHeroAsset = 'assets/art/guide/archive_hero.jpg';
const specimenPedestalAsset = 'assets/art/guide/specimen_pedestal.jpg';

const classificationGuides = <WasteClassification, ClassificationGuide>{
  WasteClassification.biodegradable: ClassificationGuide(
    category: WasteClassification.biodegradable,
    artAsset: 'assets/art/guide/class_biodegradable.jpg',
    tagline: 'Compostable kitchen scraps, peels, and yard trimmings',
    definition:
        'Biodegradable waste consists of organic plant and food materials that naturally break down into nutrient-rich compost through microbial action.',
    belongs: [
      'Fruit peels, vegetable trimmings, and apple cores',
      'Spent tea leaves, coffee grounds, and crushed eggshells',
      'Dry leaves, grass clippings, and small yard branches',
    ],
    doesNotBelong: [
      'Plastic produce stickers, foil pouches, or snack wrappers',
      'Used tissues or sanitary items mixed with chemicals or fluids',
      'Batteries, broken glass, or coated cartons',
    ],
    preparation:
        'Remove rubber bands, produce stickers, and plastic bags before placing organics in a covered compost bin or green collection container.',
    disposalGuidance:
        'Compost at home or place in your barangay/LGU biodegradable collection stream. Keep bins covered to prevent pests and odors.',
    environmentalSignificance:
        'Diverting organics from landfills prevents methane emissions and produces soil conditioner for gardens and coastal restoration.',
    commonMistakes:
        'Leaving plastic bags or foil tea wrappers attached to food scraps contaminates compost batches.',
    safetyConsiderations:
        'Wash hands after handling decomposing scraps and avoid adding pet waste or diseased plants to household food compost.',
    localPolicyNote:
        'Under Republic Act No. 9003 (Ecological Solid Waste Management Act), biodegradable waste is segregated at source for composting at the household or barangay Materials Recovery Facility (MRF), subject to local LGU schedules.',
  ),
  WasteClassification.recyclable: ClassificationGuide(
    category: WasteClassification.recyclable,
    artAsset: 'assets/art/guide/class_recyclable.jpg',
    tagline: 'Clean paper, cardboard, metals, glass, and accepted rigid plastics',
    definition:
        'Recyclable materials are clean, dry packaging and paper streams that can be recovered, sorted by material type, and reprocessed into new products.',
    belongs: [
      'Clean plastic beverage bottles and rigid food tubs',
      'Aluminum beverage cans and rinsed steel food cans',
      'Clean glass bottles and jars without food residue',
      'Dry newspapers, office paper, paper bags, and flattened cardboard',
    ],
    doesNotBelong: [
      'Soiled tissues, greasy food wrappers, and multi-layer sachets',
      'Expanded polystyrene foam cups and contaminated pouches',
      'Light bulbs, batteries, or hazardous chemical containers',
    ],
    preparation:
        'Empty liquids, rinse food containers lightly, let them air-dry, and flatten cardboard boxes to save collection space.',
    disposalGuidance:
        'Deliver clean recyclables to your barangay MRF, junk shop, or designated blue recycling collection bin.',
    environmentalSignificance:
        'Recovering paper, glass, aluminum, and rigid plastic reduces raw resource extraction, saves energy, and keeps durable packaging out of coastal waterways.',
    commonMistakes:
        'Putting wet or food-soiled paper and unwashed containers into recycling ruins entire bales of clean paper and cardboard.',
    safetyConsiderations:
        'Handle glass jars carefully and keep sharp metal can lids tucked inside when possible.',
    localPolicyNote:
        'RA 9003 promotes source recovery through barangay MRFs and accredited recyclers. Accepted plastic resin codes and glass colors vary by municipality or facility.',
  ),
  WasteClassification.residual: ClassificationGuide(
    category: WasteClassification.residual,
    artAsset: 'assets/art/guide/class_residual.jpg',
    tagline: 'Non-recyclable, soiled, or multi-layer household waste',
    definition:
        'Residual waste includes everyday items that cannot be composted or economically recycled due to contamination, hygiene use, or mixed laminated materials.',
    belongs: [
      'Multi-layer snack wrappers, foil pouches, and single-use sachets',
      'Used tissues, disposable diapers, and sanitary pads',
      'Disposable masks, foam trays, and heavily soiled food pouches',
    ],
    doesNotBelong: [
      'Clean recyclable bottles, cans, glass, and dry paper',
      'Compostable fruit peels and garden trimmings',
      'Batteries, electronics, fluorescent lamps, or chemical bottles',
    ],
    preparation:
        'Drain excess liquids, wrap hygiene items securely, and keep residuals separate from clean recyclables and organics.',
    disposalGuidance:
        'Seal in a sturdy residual bag or bin for scheduled municipal/LGU sanitary landfill collection.',
    environmentalSignificance:
        'Containing residuals properly prevents windblown litter from reaching storm drains and beaches, while reducing single-use sachets lowers total landfill volume.',
    commonMistakes:
        'Tossing metallic-looking snack wrappers or soiled paper into the recyclable bin causes contamination.',
    safetyConsiderations:
        'Keep disposable masks and hygiene waste sealed to protect waste collectors.',
    localPolicyNote:
        'Under RA 9003 and DENR-EMB guidelines, residual waste goes to authorized sanitary disposal facilities; some LGUs operate specialized plastic-to-brick or co-processing programs for clean dry sachets.',
  ),
  WasteClassification.special: ClassificationGuide(
    category: WasteClassification.special,
    artAsset: 'assets/art/guide/class_special.jpg',
    tagline: 'Batteries, electronics, lamps, and household hazardous items',
    definition:
        'Special waste covers household hazardous and electronic items that contain heavy metals, corrosive chemicals, or fire-risk energy cells requiring separate handling.',
    belongs: [
      'Used dry-cell batteries and swollen or spent power banks',
      'Broken phones, circuit boards, remotes, chargers, and cables',
      'Fluorescent bulbs/tubes and household chemical containers',
    ],
    doesNotBelong: [
      'Ordinary food scraps, paper, or clean beverage bottles',
      'Standard non-hazardous plastic wrappers',
    ],
    preparation:
        'Keep items intact—never crush, puncture, burn, or dismantle batteries, bulbs, or electronics. Tape battery terminals if damaged.',
    disposalGuidance:
        'Store in a cool, dry, ventilated container away from children and heat, then hand over to an LGU special-waste drop-off, e-waste event, or accredited treater.',
    environmentalSignificance:
        'Separate collection prevents toxic mercury, lead, and lithium fires in collection trucks and protects groundwater and marine life.',
    commonMistakes:
        'Throwing batteries or electronics into residual or metal recycling bins can cause truck fires and toxic leaks.',
    safetyConsiderations:
        'Do not break fluorescent tubes or open lithium power banks. If a battery swells or leaks, contact your local waste authority or manufacturer.',
    localPolicyNote:
        'RA 9003 and DENR Administrative Orders require separate household hazardous and e-waste collection through designated LGU, retail take-back, or DENR-accredited facilities.',
  ),
};

const Map<String, SpecimenSupplementalInfo> specimenSupplementalCatalog = {
  'banana': SpecimenSupplementalInfo(
    keywords: ['fruit', 'compost', 'food waste', 'peel'],
    commonSources: ['Kitchen prep', 'Snacks', 'School lunches'],
    preparation: 'Remove any produce sticker before composting.',
    recyclingConsiderations: 'Not recyclable; breaks down quickly in aerobic compost.',
    commonMistakes: 'Leaving plastic fruit stickers attached.',
  ),
  'bottle': SpecimenSupplementalInfo(
    keywords: ['pet', 'plastic bottle', 'drink bottle', 'beverage'],
    commonSources: ['Beverages', 'Water bottles', 'Takeout drinks'],
    preparation: 'Empty liquid, rinse lightly, and replace cap if accepted locally.',
    recyclingConsiderations: 'High recovery value when clean and uncrushed or flattened per LGU rules.',
    commonMistakes: 'Leaving sugary drinks or food inside the bottle.',
  ),
  'tissue': SpecimenSupplementalInfo(
    keywords: ['napkin', 'paper towel', 'hygiene', 'soiled paper'],
    commonSources: ['Bathrooms', 'Dining tables', 'Desks'],
    preparation: 'Keep dry and bagged with residual waste.',
    recyclingConsiderations: 'Short, soiled fibers cannot enter clean paper recycling.',
    commonMistakes: 'Sorting tissues into recyclable paper.',
  ),
  'battery': SpecimenSupplementalInfo(
    keywords: ['aa', 'cell', 'power', 'hazardous', 'e-waste'],
    commonSources: ['Remotes', 'Flashlights', 'Toys'],
    preparation: 'Keep intact; tape terminals before storing for drop-off.',
    recyclingConsiderations: 'Recovered only through dedicated battery recyclers.',
    commonMistakes: 'Tossing into residual or metal bins where short-circuits can spark fires.',
  ),
  'newspaper': SpecimenSupplementalInfo(
    keywords: ['paper', 'print', 'newsprint'],
    commonSources: ['Home reading', 'Offices', 'Shops'],
    preparation: 'Keep dry and bundle flat.',
    recyclingConsiderations: 'Widely accepted in paper recovery programs.',
    commonMistakes: 'Recycling wet or oil-stained newspaper.',
  ),
  'cardboard': SpecimenSupplementalInfo(
    keywords: ['box', 'carton', 'corrugated', 'parcel'],
    commonSources: ['Deliveries', 'Groceries', 'Storage'],
    preparation: 'Remove excess tape and flatten boxes.',
    recyclingConsiderations: 'Clean corrugated cardboard is a top-value paper stream.',
    commonMistakes: 'Recycling grease-soaked pizza boxes.',
  ),
  'aluminum': SpecimenSupplementalInfo(
    keywords: ['soda can', 'tin', 'metal can', 'drink can'],
    commonSources: ['Soda', 'Iced coffee', 'Canned drinks'],
    preparation: 'Empty and rinse lightly.',
    recyclingConsiderations: 'Aluminum can be recycled repeatedly with major energy savings.',
    commonMistakes: 'Putting unemptied cans into mixed paper.',
  ),
  'glass-bottle': SpecimenSupplementalInfo(
    keywords: ['glass', 'bottle', 'beverage glass'],
    commonSources: ['Condiments', 'Beverages'],
    preparation: 'Rinse clean and remove metal caps.',
    recyclingConsiderations: 'Intact glass bottles are widely recoverable.',
    commonMistakes: 'Mixing broken window glass or ceramics with container glass.',
  ),
  'phone': SpecimenSupplementalInfo(
    keywords: ['smartphone', 'mobile', 'ewaste', 'electronics'],
    commonSources: ['Old devices', 'Electronics'],
    preparation: 'Back up and wipe data; keep battery intact.',
    recyclingConsiderations: 'Contains precious metals and lithium battery requiring e-waste take-back.',
    commonMistakes: 'Throwing old phones into regular household trash.',
  ),
  'power-bank': SpecimenSupplementalInfo(
    keywords: ['lithium', 'charger', 'battery pack', 'swollen'],
    commonSources: ['Portable electronics', 'Travel gear'],
    preparation: 'Never puncture or crush; store away from heat.',
    recyclingConsiderations: 'Must go to specialized lithium/e-waste collection.',
    commonMistakes: 'Compacting power banks in residual collection trucks.',
  ),
};

SpecimenSupplementalInfo supplementalInfoFor(WasteItemDefinition item) {
  final custom = specimenSupplementalCatalog[item.id];
  if (custom != null) return custom;
  final categoryLabel = item.category.label.toLowerCase();
  final materialLabel = item.mazeMaterial?.label.toLowerCase();
  return SpecimenSupplementalInfo(
    keywords: [
      categoryLabel,
      ?materialLabel,
      ...item.name.toLowerCase().split(' '),
    ],
    commonSources: switch (item.category) {
      WasteClassification.biodegradable => const ['Kitchen prep', 'Household meals', 'Garden care'],
      WasteClassification.recyclable => const ['Beverage & food packaging', 'Home & school supplies'],
      WasteClassification.residual => const ['Packaged goods', 'Daily hygiene & cleanup'],
      WasteClassification.special => const ['Household electronics', 'Maintenance & lighting'],
    },
    preparation: classificationGuides[item.category]!.preparation,
    recyclingConsiderations: switch (item.category) {
      WasteClassification.recyclable =>
        'Accepted when clean, dry, and sorted according to local MRF or junk-shop guidelines.',
      WasteClassification.biodegradable =>
        'Best diverted to composting rather than recycling or landfill.',
      WasteClassification.residual =>
        'Not recyclable through standard municipal streams; minimize single-use equivalents when possible.',
      WasteClassification.special =>
        'Requires specialized hazardous or e-waste treatment; never mix with standard recyclables.',
    },
    commonMistakes: item.recognitionTip ?? classificationGuides[item.category]!.commonMistakes,
  );
}
