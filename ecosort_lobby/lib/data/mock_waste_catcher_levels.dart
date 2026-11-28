import '../models/level_definition.dart';
import 'mock_waste_catalog.dart';

const sortingDepotStages = [
  CampaignStage('depot', 'Depot Training', 1, 'assets/art/campaign/depot.webp'),
  CampaignStage('coastal', 'Coastal Cleanup', 2, 'assets/art/campaign/coastal.webp'),
  CampaignStage('industrial', 'Industrial Rush', 3, 'assets/art/campaign/industrial.webp'),
  CampaignStage('mastery', 'Eco Mastery', 4, 'assets/art/campaign/mastery.webp'),
];

typedef _LevelSeed = ({
  String id,
  String title,
  String description,
  int stage,
  int seconds,
  int lives,
  int accuracy,
  int active,
  int intervalMs,
  double speed,
  int count,
  int target,
  List<String> pool,
});

const _familiar = ['banana','bottle','tissue','battery','apple','aluminum','wrapper','phone'];
const _depot = [..._familiar,'orange','cardboard','mask','charger','eggshell','paper-bag'];
const _coastal = [..._depot,'rind','branch','leaf','glass-bottle','rigid-tub','sachet','cable','bulb'];
const _plastic = ['banana','bottle','rigid-tub','dirty-pouch','sachet','wrapper','foil-pouch','mask','battery','aluminum'];
const _organic = ['banana','apple','orange','vegetables','leaf','grass','eggshell','rind','tea','branch','tissue','cardboard','bottle','battery'];
const _residual = ['diaper','wrapper','dirty-pouch','pad','sachet','mask','foil-pouch','cup','foam','tissue','bottle','office-paper','banana','remote'];
const _special = ['battery','phone','tube','cable','power-bank','circuit','charger','bulb','remote','chemical','aluminum','cardboard','tissue','apple'];
const _recycling = ['bottle','aluminum','cardboard','newspaper','office-paper','glass-bottle','jar','steel','rigid-tub','paper-bag','dirty-pouch','foil-pouch','cup','apple','remote'];
const _all = <String>[];

const _levels = <_LevelSeed>[
  (id:'wc-sorting-basics', title:'Sorting Basics', description:'Drag familiar waste into the four fixed bins.', stage:0, seconds:60, lives:5, accuracy:60, active:1, intervalMs:2300, speed:.145, count:8, target:600, pool:_familiar),
  (id:'wc-recycling-rush', title:'Recycling Rush', description:'Separate clean recyclables from look-alike packaging.', stage:0, seconds:60, lives:5, accuracy:65, active:1, intervalMs:2050, speed:.150, count:10, target:800, pool:_depot),
  (id:'wc-waste-challenge', title:'Waste Challenge', description:'Sort a mixed delivery before it reaches the bottom.', stage:0, seconds:60, lives:5, accuracy:65, active:2, intervalMs:1850, speed:.163, count:12, target:950, pool:_depot),
  (id:'wc-sorting-under-pressure', title:'Sorting Under Pressure', description:'Prioritize the lower items as deliveries speed up.', stage:0, seconds:60, lives:5, accuracy:70, active:2, intervalMs:1710, speed:.173, count:14, target:1100, pool:_coastal),
  (id:'wc-eco-sorting-master', title:'Eco Sorting Master', description:'Prove your grasp of all four depot classifications.', stage:0, seconds:60, lives:5, accuracy:70, active:2, intervalMs:1650, speed:.183, count:16, target:1250, pool:_all),
  (id:'wc-shoreline-sweep', title:'Shoreline Sweep', description:'Recover material from the shoreline collection route.', stage:1, seconds:75, lives:5, accuracy:70, active:2, intervalMs:1590, speed:.192, count:17, target:1350, pool:_coastal),
  (id:'wc-plastic-patrol', title:'Plastic Patrol', description:'Distinguish accepted rigid plastic from thin, mixed packaging.', stage:1, seconds:75, lives:5, accuracy:70, active:2, intervalMs:1520, speed:.201, count:18, target:1450, pool:_plastic),
  (id:'wc-organic-overload', title:'Organic Overload', description:'Rescue compostable material from a busy mixed delivery.', stage:1, seconds:75, lives:5, accuracy:75, active:3, intervalMs:1450, speed:.210, count:20, target:1650, pool:_organic),
  (id:'wc-harbor-cleanup', title:'Harbor Cleanup', description:'Triage simultaneous arrivals from the harbor route.', stage:1, seconds:75, lives:5, accuracy:75, active:3, intervalMs:1390, speed:.219, count:21, target:1750, pool:_coastal),
  (id:'wc-coastal-champion', title:'Coastal Champion', description:'Keep the waterfront clean through a longer mixed shift.', stage:1, seconds:75, lives:5, accuracy:75, active:3, intervalMs:1330, speed:.226, count:23, target:1900, pool:_all),
  (id:'wc-conveyor-chaos', title:'Conveyor Chaos', description:'Stay ahead of the industrial conveyor’s tightly spaced load.', stage:2, seconds:90, lives:4, accuracy:75, active:3, intervalMs:1270, speed:.233, count:24, target:2000, pool:_all),
  (id:'wc-residual-rush', title:'Residual Rush', description:'Recognize multilayer and contaminated residual packaging.', stage:2, seconds:90, lives:4, accuracy:80, active:3, intervalMs:1210, speed:.240, count:26, target:2200, pool:_residual),
  (id:'wc-special-waste-alert', title:'Special Waste Alert', description:'Identify old electronics, lamps and other special waste.', stage:2, seconds:90, lives:4, accuracy:80, active:4, intervalMs:1150, speed:.247, count:27, target:2300, pool:_special),
  (id:'wc-recycling-frenzy', title:'Recycling Frenzy', description:'Recover clean material at industrial conveyor speed.', stage:2, seconds:90, lives:4, accuracy:80, active:4, intervalMs:1100, speed:.255, count:29, target:2500, pool:_recycling),
  (id:'wc-industrial-expert', title:'Industrial Expert', description:'Keep accuracy high across a heavy mixed industrial shift.', stage:2, seconds:90, lives:4, accuracy:85, active:4, intervalMs:1050, speed:.263, count:30, target:2650, pool:_all),
  (id:'wc-rapid-recovery', title:'Rapid Recovery', description:'Move promptly from one release to the next.', stage:3, seconds:90, lives:3, accuracy:85, active:4, intervalMs:1000, speed:.269, count:31, target:2700, pool:_all),
  (id:'wc-zero-waste-mission', title:'Zero Waste Mission', description:'Treat every delivery carefully with very few remaining chances.', stage:3, seconds:90, lives:3, accuracy:85, active:4, intervalMs:960, speed:.276, count:32, target:2800, pool:_all),
  (id:'wc-sorting-storm', title:'Sorting Storm', description:'Manage multiple items through the busiest depot lanes.', stage:3, seconds:90, lives:3, accuracy:85, active:5, intervalMs:920, speed:.283, count:34, target:3000, pool:_all),
  (id:'wc-ultimate-cleanup', title:'Ultimate Cleanup', description:'Balance speed and precision across a demanding mixed delivery.', stage:3, seconds:90, lives:3, accuracy:90, active:5, intervalMs:880, speed:.291, count:36, target:3200, pool:_all),
  (id:'wc-guardian-of-tideglass', title:'Guardian of Tideglass', description:'Lead the outpost’s final, fastest reclamation shift.', stage:3, seconds:90, lives:3, accuracy:90, active:5, intervalMs:850, speed:.300, count:38, target:3400, pool:_all),
];

const _difficulties = ['Beginner','Easy','Normal','Hard','Expert'];

final mockWasteCatcherLevels = List<LevelDefinition>.unmodifiable([
  for (var index = 0; index < _levels.length; index++)
    _definition(_levels[index], index),
]);

LevelDefinition _definition(_LevelSeed row, int index) {
  final previous = index == 0 ? null : _levels[index - 1];
  return LevelDefinition(
    id: row.id,
    title: row.title,
    difficulty: index < _difficulties.length
        ? _difficulties[index]
        : ['Intermediate', 'Advanced', 'Expert'][row.stage - 1],
    description: row.description,
    objectives: [
      'Process at least ${row.count} items while keeping ${row.accuracy}% accuracy.',
      'Reach ${row.target} points with at least one life remaining.',
    ],
    classifications: WasteClassification.values,
    stage: sortingDepotStages[row.stage],
    prerequisiteIds: [if (previous != null) previous.id],
    unlockRequirement: previous == null ? null : 'Complete Level $index, ${previous.title}, to unlock this level.',
    settings: LevelSettings(
      timeLimitSeconds: row.seconds,
      startingLives: row.lives,
      requiredAccuracyPercent: row.accuracy.toDouble(),
      targetScore: row.target,
      minimumProcessed: row.count,
      fallingSpeed: row.speed,
      fallingSpeedLabel: ['Measured','Brisk','Fast','Expert'][row.stage],
      spawn: SpawnRules(Duration(milliseconds: row.intervalMs), row.active),
      wasteItemIds: List.unmodifiable(row.pool.isEmpty ? wasteCatalog.map((item) => item.id) : row.pool),
      scoring: SortingRules(
        missedLifeCost: index == 0 ? 0 : 1,
        comboMultipliers: index == 0 ? const {} : const {3:1.2,5:1.5,10:2},
      ),
      starThresholds: [
        StarThreshold(row.target, row.accuracy.toDouble(), 1),
        StarThreshold(row.target, (row.accuracy + 5).clamp(80, 95).toDouble(), 1),
        StarThreshold((row.target * 1.08).round(), (row.accuracy + 8).clamp(92, 98).toDouble(), 2),
      ],
      xpReward: 80 + index * 10,
    ),
  );
}
