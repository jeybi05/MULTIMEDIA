import '../data/mock_waste_catalog.dart';
import '../models/level_definition.dart';
import '../models/maze_material.dart';
import '../models/waste_item.dart';
import 'quiz_question.dart';

final generalOptions = List<QuizOption>.unmodifiable(
  WasteClassification.values.map((kind) => QuizOption(kind.name, kind.label)),
);
final materialOptions = List<QuizOption>.unmodifiable(
  MazeMaterial.values.map((kind) => QuizOption(kind.name, kind.label)),
);

final localQuizQuestions = List<QuizQuestion>.unmodifiable([
  for (final item in wasteCatalog.where((item) => item.enabled)) _specimen(item, material: false),
  for (final item in wasteCatalog.where((item) => item.enabled && item.mazeMaterial != null))
    _specimen(item, material: true),
  ..._claims.map((entry) {
    final (id, topic, prompt, answer, explanation) = entry;
    return QuizQuestion(id: 'claim-$id', kind: QuizKind.truth, topic: topic, difficulty: 2,
      prompt: prompt, explanation: explanation,
      task: ChoiceTask(const [QuizOption('true', 'True'), QuizOption('false', 'False')],
        answer ? 'true' : 'false'));
  }),
  ..._cases.map((entry) {
    final (id, topic, prompt, choices, explanation) = entry;
    return QuizQuestion(id: 'case-$id', kind: QuizKind.scenario, topic: topic, difficulty: 2,
      prompt: prompt, explanation: explanation, art: _caseArt(topic),
      task: ChoiceTask([for (final (index, label) in choices.indexed) QuizOption('action-$index', label)], 'action-0'));
  }),
  ..._matching.map((entry) {
    final (id, topic, prompt, materials, ids) = entry;
    final items = {for (final item in wasteCatalog) item.id: item};
    return QuizQuestion(id: 'match-$id', kind: QuizKind.matching, topic: topic, difficulty: 2,
      prompt: prompt,
      explanation: materials
        ? 'Match the specimen to its main material. Collection still depends on the condition of the item and local acceptance.'
        : 'Match the whole item to its Tideglass stream, taking its condition and handling needs into account.',
      task: MatchTask(materials ? materialOptions : generalOptions, {
        for (final id in ids) id: materials ? items[id]!.mazeMaterial!.name : items[id]!.category.name,
      }, materials: materials));
  }),
  ..._procedures.map((entry) {
    final (id, topic, prompt, steps, explanation) = entry;
    return QuizQuestion(id: 'order-$id', kind: QuizKind.sequence, topic: topic, difficulty: 3,
      prompt: prompt, explanation: explanation,
      task: SequenceTask([for (final (index, step) in steps.indexed) QuizOption('step-$index', step)],
        [[for (var index = 0; index < steps.length; index++) 'step-$index']]));
  }),
]);

QuizQuestion _specimen(WasteItemDefinition item, {required bool material}) => QuizQuestion(
  id: '${material ? 'material' : 'visual'}-${item.id}',
  kind: material ? QuizKind.material : QuizKind.visual,
  topic: switch (item.category) {
    WasteClassification.biodegradable => QuizTopic.organics,
    WasteClassification.special => QuizTopic.special,
    WasteClassification.recyclable => QuizTopic.materials,
    WasteClassification.residual => QuizTopic.sorting,
  },
  tag: material ? item.mazeMaterial!.name : item.category.name,
  difficulty: item.difficulty,
  prompt: material ? 'Which material group best describes this specimen?'
    : 'Which general waste stream does Tideglass use for this specimen?',
  explanation: material
    ? '${item.name} belongs to the ${item.mazeMaterial!.label.toLowerCase()} group. ${item.recognitionTip ?? item.explanation}'
    : item.explanation,
  itemId: item.id,
  task: ChoiceTask(material ? materialOptions : generalOptions,
    material ? item.mazeMaterial!.name : item.category.name),
);

String _caseArt(QuizTopic topic) => switch (topic) {
  QuizTopic.coast || QuizTopic.collection => 'assets/art/quiz/fieldwork.jpg',
  QuizTopic.materials || QuizTopic.special => 'assets/art/quiz/materials.jpg',
  QuizTopic.organics => 'assets/art/quiz/mastery.jpg',
  _ => 'assets/art/quiz/foundations.jpg',
};

const _claims = [
  ('source',QuizTopic.sorting,'Segregation starts where waste is generated.',true,'Separating streams at home or school makes collection and recovery easier.'),
  ('symbols',QuizTopic.sorting,'A red bin has the same waste category in every collection system.',false,'Read the written label. Bin colors vary between places and programs.'),
  ('tissue',QuizTopic.materials,'Used tissues can contaminate a batch of clean paper.',true,'Keep used tissues separate from the clean paper stream.'),
  ('plastic',QuizTopic.materials,'A recycling symbol alone guarantees that your local service accepts the item.',false,'Acceptance varies with the material, shape, and collection program.'),
  ('glass',QuizTopic.materials,'A glass drinking cup and a glass food jar are always accepted together.',false,'Collection can distinguish container glass from cookware and drinking glasses.'),
  ('paper',QuizTopic.materials,'Keeping accepted paper dry helps preserve its value for recycling.',true,'Moisture can damage the paper and contaminate the collection batch.'),
  ('metal',QuizTopic.materials,'An empty accepted aluminum beverage can is a metal specimen.',true,'The body of this packaging is aluminum, which is a metal.'),
  ('battery',QuizTopic.special,'A leaking battery belongs with clean metal cans.',false,'Keep people away and ask a responsible adult or collection service for guidance.'),
  ('lamp',QuizTopic.special,'Broken fluorescent lamps should be reported to a responsible adult or designated service.',true,'Keep clear of fragments and follow the applicable local handling guidance.'),
  ('electronics',QuizTopic.special,'An old phone belongs in the same recycling slot as a clean plastic bottle.',false,'Phones have components and batteries that need an appropriate collection route.'),
  ('compost',QuizTopic.organics,'A composting system needs the right feedstock and appropriate conditions.',true,'Composting is a managed process. Check what your system accepts.'),
  ('mixed',QuizTopic.organics,'An ordinary plastic bag becomes acceptable in a local compost bin if it holds leaves.',false,'An ordinary plastic bag can contaminate the organics stream.'),
  ('leaves',QuizTopic.organics,'Dry leaves can supply carbon-rich material in an appropriate compost system.',true,'Accepted dry plant matter can complement wetter organics.'),
  ('sticker',QuizTopic.organics,'A conventional plastic produce sticker belongs in the compost with the peel.',false,'Remove ordinary plastic labels before adding accepted food scraps.'),
  ('prevention',QuizTopic.prevention,'Refilling a durable water bottle can avoid single-use packaging.',true,'Reusing a suitable bottle can prevent waste before it is created.'),
  ('repair',QuizTopic.prevention,'Repairing a usable item can delay the need to discard it.',true,'Safe repair and continued use can extend the useful life of a product.'),
  ('drains',QuizTopic.coast,'Litter in a street drain can travel to a waterway.',true,'Runoff can move litter through drainage networks toward rivers and coasts.'),
  ('tide',QuizTopic.coast,'It is safe to enter rising water to collect litter during a school cleanup.',false,'Stay above the waterline and notify the event leader when conditions change.'),
  ('mrf',QuizTopic.collection,'A materials recovery facility can support sorting and recovery of accepted waste streams.',true,'A local facility can help prepare streams for composting or material recovery.'),
  ('burn',QuizTopic.collection,'Open burning is a suitable way to manage mixed household solid waste.',false,'Open burning of solid waste is prohibited under RA 9003. Use the appropriate local service.'),
];

const _cases = [
  ('canteen-paper',QuizTopic.sorting,'The school collection accepts clean paper. A lunch tray holds a dry flyer and a greasy wrapper. How should the team sort them?',
    ['Keep the clean flyer with paper and follow the residual route for the wrapper.','Place the flyer and greasy wrapper together in paper.','Put both in the organics bin.'],
    'Separating the clean flyer keeps food grease out of the paper stream.'),
  ('unknown-label',QuizTopic.sorting,'A volunteer sees an unmarked container beside labeled sorting bins. What should they do before putting waste inside?',
    ['Ask the station lead which stream the container serves.','Decide from the container color.','Assume it takes all recyclables.'], 'A written label or staff confirmation is a better guide than color.'),
  ('recycling-tub',QuizTopic.materials,'A family has an empty rigid plastic tub. Which detail matters when choosing its route?',
    ['Whether the local program accepts that type of rigid plastic.','Whether the tub feels light.','Whether the lid has the same color.'], 'Material and local acceptance determine whether to use the collection stream.'),
  ('office-paper',QuizTopic.materials,'A stack of clean office paper arrived beside a leaking drink. Which action protects the usable paper?',
    ['Move the still-dry sheets away from the spill.','Put the dry sheets on top of the wet pile.','Store both under the dripping container.'], 'Keeping dry paper separate protects the clean stream.'),
  ('jar-lid',QuizTopic.materials,'The collection instructions accept empty glass jars and ask residents to separate lids. How should this jar be prepared?',
    ['Follow the label’s separate instructions for the jar and lid.','Leave the lid attached because both fit in the bin.','Put the jar into the metal stream with its lid.'], 'Use the posted instructions for each component.'),
  ('empty-metal',QuizTopic.materials,'The facility accepts clean empty beverage cans. A can still contains soda. What fits that collection rule?',
    ['Empty and prepare the can according to the facility instructions.','Send the can with the soda still inside.','Place it with the dry paper.'], 'Removing contents helps keep the accepted stream clean.'),
  ('compost-pilot',QuizTopic.organics,'A school compost pilot lists fruit and vegetable scraps as accepted. Where should its plain apple core go?',
    ['Use the labeled collection for accepted fruit scraps.','Put it with clean paper.','Leave it on the pavement for someone else.'], 'The apple core is within the school’s stated organics program.'),
  ('compost-liner',QuizTopic.organics,'A conventional plastic liner holds accepted vegetable scraps. What should happen at this school’s drop-off?',
    ['Separate the liner from the scraps using the school’s posted procedure.','Place liner and scraps together in compost.','Place the whole bundle in paper.'], 'The liner can contaminate the organics stream.'),
  ('grease-bin',QuizTopic.organics,'A local compost station lists plant trimmings only. A student has cooking oil to discard. What should the student do?',
    ['Ask a responsible adult for the designated local oil route.','Pour it onto the compost pile.','Pour it into a storm drain.'], 'Liquid oil needs its own guidance and can harm waterways.'),
  ('used-battery',QuizTopic.special,'A student notices a damaged battery on the school grounds. What is the safest response?',
    ['Keep clear and report the location to a teacher.','Put it in the metal bin.','Carry it to the classroom to identify it.'], 'Damaged batteries should be handled only through the proper supervised procedure.'),
  ('old-phone',QuizTopic.special,'A family is retiring a phone that cannot be repaired. Which route best fits the item?',
    ['Ask about a designated electronics take-back or collection program.','Put it in the plastic bin.','Break it up before mixed collection.'], 'Electronics need a collection channel suitable for their components.'),
  ('syringe',QuizTopic.special,'A community volunteer finds a discarded syringe among harmless litter. What should the volunteer do?',
    ['Keep clear, warn others nearby, and report it to the event lead.','Pick it up and put it into the glass bin.','Ask a child to move it to the collection pile.'], 'Let trained personnel handle sharps through the designated procedure.'),
  ('chemical',QuizTopic.special,'An unlabeled container is leaking beside the collection point. How should a student respond?',
    ['Keep away and notify the responsible adult or local service.','Open it to find out what it contains.','Pour the contents into another bin.'], 'Unknown leaking substances should be reported without direct handling.'),
  ('refill',QuizTopic.prevention,'A school is choosing between repeated single-use cups and a maintained refill station. Which plan prevents more cup waste?',
    ['Provide refills and encourage suitable reusable bottles.','Buy disposable cups in larger boxes.','Change the color of disposable cups.'], 'Refilling prevents packaging waste at the source.'),
  ('portion',QuizTopic.prevention,'A canteen notices that many students leave rice uneaten. Which action directly reduces that waste?',
    ['Offer smaller starting portions with the option for more.','Buy another bin for the same portions.','Only change the label on the bin.'], 'Flexible portions reduce surplus food before it becomes waste.'),
  ('notebook',QuizTopic.prevention,'A notebook has many unused pages and can still be used safely. What should a student do first?',
    ['Use the remaining pages for drafts or notes.','Discard it so a new notebook can take its place.','Wet the pages before storing it.'], 'Using remaining pages extends the useful life of the notebook.'),
  ('school-audit',QuizTopic.prevention,'Students want to measure whether a reusable lunch-container program is working. What should they compare?',
    ['Counts of single-use containers over comparable periods.','The color of the classroom bins.','The number of posters on one day.'], 'Comparable counts connect the change to the waste-prevention goal.'),
  ('clean-up-tide',QuizTopic.coast,'During a beach cleanup, the tide begins covering the working area. What should the group do?',
    ['Move to a safe dry area and follow the event lead.','Stay in the rising water to finish the row.','Send one volunteer alone past the boundary.'], 'Pause the work and prioritize the group’s safety.'),
  ('storm-drain',QuizTopic.coast,'Litter is visible inside a deep storm drain. What is the appropriate response?',
    ['Report its location to the responsible service.','Climb down to pull it out.','Push it farther into the drain.'], 'Trained personnel can address the obstruction safely.'),
  ('wind',QuizTopic.coast,'Light wrappers keep blowing from a cleanup staging point toward the shore. Which adjustment helps?',
    ['Secure filled bags and keep them inside the approved staging area.','Leave bags open beside the water.','Move loose wrappers closer to the tide to collect them later.'], 'Containing lightweight litter keeps it from escaping during collection.'),
  ('segregated-day',QuizTopic.collection,'Your barangay collects separate streams on different days. When should you set out a bag of clean accepted recyclables?',
    ['Follow the posted schedule for that stream.','Use whichever collection time is earliest.','Combine it with food scraps to avoid a second trip.'], 'Use the local schedule and keep streams separate.'),
  ('drop-off',QuizTopic.collection,'A resident learns that a proposal for paper recovery depends on a local facility. What should the team verify before launch?',
    ['Which paper the facility accepts and how the handoff works.','Only the color of the collection bins.','That all paper products look similar.'], 'Knowing the receiving stream prevents an unsuitable collection plan.'),
  ('shared-booth',QuizTopic.collection,'Two volunteers receive mixed bags at a safe, supervised station. What helps the public segregate items before handing them over?',
    ['Place clear labels and examples at the intake point.','Hide the labels to avoid crowding the table.','Use the same unmarked container for every stream.'], 'A clear sorting station supports segregation at the point of disposal.'),
  ('overflow',QuizTopic.collection,'An official collection container has overflowed beside a walkway. What should a student do?',
    ['Notify the staff and use a designated alternative.','Pile another bag beside the overflow.','Move the waste into a drain.'], 'A responsible adult can manage the overflow and prevent litter from escaping.'),
];

const _matching = [
  ('starter',QuizTopic.sorting,'Assign three everyday specimens to their Tideglass streams.',false,['banana','bottle','tissue']),
  ('school-bench',QuizTopic.special,'Sort the school collection samples. A retired electronic device needs its own stream.',false,['newspaper','mask','remote']),
  ('kitchen',QuizTopic.organics,'Sort the kitchen samples by whole-item condition.',false,['rind','dirty-pouch','steel']),
  ('coast',QuizTopic.coast,'Assign the catalog samples from a supervised coastal audit to a stream.',false,['wrapper','glass-bottle','battery']),
  ('paper-test',QuizTopic.materials,'Match the clean fiber and the foil-lined packaging to the appropriate general stream.',false,['office-paper','foil-pouch','paper-bag']),
  ('garden',QuizTopic.organics,'Match both plant specimens and the contaminated tray to their streams.',false,['branch','grass','foam']),
  ('mixed-household',QuizTopic.sorting,'Compare two used hygiene items with the accepted rigid container.',false,['diaper','pad','rigid-tub']),
  ('rigid',QuizTopic.materials,'Match three rigid specimens to their main materials.',true,['glass-bottle','bottle','aluminum']),
  ('fiber-bench',QuizTopic.materials,'Match the two fiber specimens and a plant specimen to their materials.',true,['paper-bag','cardboard','tea']),
  ('container-bench',QuizTopic.materials,'Match the lidded jar, steel can, and rigid tub to their main materials.',true,['jar','steel','rigid-tub']),
  ('school-materials',QuizTopic.materials,'Match the school’s fruit, newspaper and drink container to their materials.',true,['apple','newspaper','bottle']),
  ('full-audit',QuizTopic.materials,'Match one specimen from every material on the research bench.',true,['office-paper','orange','rigid-tub','jar','aluminum']),
];

const _procedures = [
  ('record-audit',QuizTopic.prevention,'Order a school audit that needs counts before it can compare streams.',
    ['Choose a measurement period and category labels.','Count items during the chosen period.','Compare counts across the labeled categories.','Select one prevention action from the findings.'],
    'The plan defines what to count. Comparison and action depend on the collected evidence.'),
  ('pilot-review',QuizTopic.prevention,'The lab wants to check a refill pilot against a baseline. Order the evidence steps.',
    ['Record cup use before the pilot.','Introduce the refill pilot.','Measure cup use during a comparable week.','Compare the two measurements.'],
    'A baseline must precede the intervention. The comparison requires both measurements.'),
  ('labeled-jar',QuizTopic.materials,'Order the lab’s check for an accepted jar. The station requires approval before the drop.',
    ['Read the local jar and lid instructions.','Prepare the jar according to those instructions.','Ask the station lead to approve the prepared jar.','Place the approved jar in the marked collection.'],
    'The stated workflow requires the jar to be prepared and checked before collection.'),
  ('batch-card',QuizTopic.collection,'Order the station’s batch handoff. The receiving crew needs the final count on the label.',
    ['Separate the approved items into streams.','Count the items in the chosen stream.','Write that count on the handoff label.','Hand the labeled batch to the crew.'],
    'Segregation precedes counting. The final count is required on the label before handoff.'),
  ('compost-check',QuizTopic.organics,'Order the acceptance check at a supervised organics program.',
    ['Read the program’s accepted-feedstock list.','Check the offered scraps against the list.','Separate accepted scraps from ordinary packaging.','Add the accepted scraps to the marked station.'],
    'Identify accepted inputs and remove unsuitable packaging before using the organics stream.'),
  ('safe-boundary',QuizTopic.coast,'Order a supervised cleanup in which helpers enter only after the briefing.',
    ['Have the leader determine a safe dry boundary.','Brief helpers on the marked boundary and reporting procedure.','Collect ordinary litter inside the approved area.','Hand off the sorted bags at the staging point.'],
    'The leader must define and communicate the safe area before collection begins.'),
  ('report-hazard',QuizTopic.special,'Order the site’s response to a suspected leaking container. The group stays clear while the lead contacts the designated service.',
    ['Stop work in the immediate area and keep people clear.','Tell the event lead where the container was seen.','The lead reports the location to the designated service.','Wait for the lead’s instructions before resuming nearby work.'],
    'Keeping clear is the immediate action. Reporting and resumption follow the leader’s procedure.'),
  ('weigh-station',QuizTopic.collection,'Order a weigh station workflow that calculates net waste weight.',
    ['Record the empty container weight.','Place the sorted waste in the container.','Record the filled container weight.','Subtract the empty weight from the filled weight.'],
    'Subtracting the empty container weight gives the weight of the collected material alone.'),
  ('proof-label',QuizTopic.sorting,'Order a label test in which revised labels are based on observed mistakes.',
    ['Draft labels and examples for each stream.','Ask a trial group to use the station.','Record where the trial group gets confused.','Revise the labels from those observations.'],
    'The revisions rely on the trial results rather than assumptions about what people understand.'),
  ('safe-reuse',QuizTopic.prevention,'Order the school’s reuse check. The teacher must approve the cleaned container before it goes into shared use.',
    ['Ask whether the container is suitable for the intended reuse.','Clean the suitable container using the school procedure.','Have the teacher approve the cleaned container.','Place the approved container in the shared supply.'],
    'The procedure checks suitability and cleanliness before shared use.'),
];

