import '../../models/level_definition.dart';

enum TutorialStage {
  welcome(
    'Depot orientation',
    'Touch, drag and sort',
    'Welcome to the Sorting Depot. Waste items fall from above — touch and drag each one into its matching bin.',
  ),
  controls(
    'Controls guide',
    'Touch, hold and drag',
    'Touch a falling waste item and hold your finger down. Drag it toward the correct bin, then lift your finger to drop it inside.',
  ),
  bins(
    'Sorting guide',
    'Meet the four bins',
    'Tap a bin to learn what belongs inside. Look for its symbol and label.',
  ),
  correct(
    'Catch drill',
    'Sort it correctly',
    'Touch the banana peel, drag it to the Biodegradable bin, and release it inside.',
  ),
  incorrect(
    'Correction drill',
    'Learn from a mix-up',
    'Touch the battery, drag it toward a bin and release it. See what happens when it lands in the wrong one.',
  ),
  missed(
    'Timing drill',
    'Do not let it escape',
    'If you do not grab a falling item before it reaches the bottom, it counts as missed waste.',
  ),
  hud(
    'Instrument panel',
    'Read the game HUD',
    'Explore the indicators you will use during an official round.',
  ),
  practice(
    'Live practice',
    'Sort all four items',
    'Touch each falling item, drag it to its matching bin, and release. Try to sort all four correctly.',
  ),
  ready(
    'Training complete',
    'Ready for your shift',
    'You practiced all four bins. Touch a falling item, drag it to the right bin, and release before it escapes.',
  );

  const TutorialStage(this.station, this.title, this.instruction);
  final String station;
  final String title;
  final String instruction;
}

class TutorialWasteItem {
  const TutorialWasteItem(this.id, this.name, this.category, this.explanation);

  final String id;
  final String name;
  final WasteClassification category;
  final String explanation;

  String get asset => 'assets/art/tutorial/$id.webp';
}

const bananaPeel = TutorialWasteItem(
  'banana',
  'Banana peel',
  WasteClassification.biodegradable,
  'Banana peels break down naturally with other food scraps.',
);
const plasticBottle = TutorialWasteItem(
  'bottle',
  'Clean plastic bottle',
  WasteClassification.recyclable,
  'Clean plastic bottles can be made into new materials where the local program accepts them.',
);
const usedTissue = TutorialWasteItem(
  'tissue',
  'Used tissue',
  WasteClassification.residual,
  'Used tissues go in residual waste in this sorting guide. They do not belong with clean paper recycling.',
);
const usedBattery = TutorialWasteItem(
  'battery',
  'Used battery',
  WasteClassification.special,
  'Used batteries need separate collection because they require special handling.',
);

const tutorialItems = [bananaPeel, plasticBottle, usedTissue, usedBattery];
const tutorialFallDuration = Duration(milliseconds: 3100);

class BinLesson {
  const BinLesson(this.description, this.examples);
  final String description;
  final List<String> examples;
}

const binLessons = {
  WasteClassification.biodegradable: BinLesson(
    'Organic material that can naturally decompose.',
    ['Banana peels', 'Vegetable scraps', 'Fruit peels', 'Dried leaves'],
  ),
  WasteClassification.recyclable: BinLesson(
    'Clean materials that your local recycling program can collect and process.',
    [
      'Clean plastic bottles',
      'Aluminum cans',
      'Clean cardboard',
      'Clean paper',
    ],
  ),
  WasteClassification.residual: BinLesson(
    'Waste that your local program ordinarily cannot compost or recycle.',
    ['Used tissues', 'Food-soiled wrappers', 'Non-recyclable snack wrappers'],
  ),
  WasteClassification.special: BinLesson(
    'Items that require separate collection or appropriate disposal.',
    ['Used batteries', 'Small electronics', 'Fluorescent lamps'],
  ),
};

const hudExamples = <(String, String, String)>[
  ('Score', '—', 'Correct sorts earn points toward your objective.'),
  ('Time', 'If timed', 'Shows how long you have left in a timed level.'),
  ('Lives', 'If enabled', 'Some levels limit the number of mistakes allowed.'),
  ('Correct', '3', 'Counts items dragged into their matching bin.'),
  ('Incorrect', '1', 'Counts items dropped into the wrong bin.'),
  ('Missed', '0', 'Counts items that fell past the bins without being sorted.'),
  (
    'Accuracy',
    '75%',
    'Shows the share of attempts sorted correctly in this example.',
  ),
  (
    'Objective',
    'Level goal',
    'Check the current level goal before you begin.',
  ),
];

enum CatchKind { correct, incorrect, missed }

String catchTitle(CatchKind kind) => switch (kind) {
  CatchKind.correct => 'Correct sort!',
  CatchKind.incorrect => 'Wrong bin — try again',
  CatchKind.missed => 'Item escaped',
};

String catchExplanation(
  CatchKind kind,
  TutorialWasteItem item,
) => switch (kind) {
  CatchKind.correct =>
    '${item.explanation} Correct sorts earn points in an official round.',
  CatchKind.incorrect =>
    '${item.name} belongs in ${item.category.label}. ${item.explanation}',
  CatchKind.missed =>
    'Touch and drag the item into the ${item.category.label} bin before it reaches the bottom.',
};

String? drillNote(TutorialStage stage) => switch (stage) {
  TutorialStage.incorrect => 'Dropping into the wrong bin can affect your accuracy and may cost a life depending on the level.',
  TutorialStage.missed => 'An item escapes if it reaches the bottom without being dragged into a bin.',
  _ => null,
};
