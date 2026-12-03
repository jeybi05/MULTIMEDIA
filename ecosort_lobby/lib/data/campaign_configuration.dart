import 'dart:convert';
import 'dart:math';

import '../expedition/supabase_auth_repository.dart';
import '../maze/maze_levels.dart';
import '../models/level_definition.dart';
import '../models/lobby_data.dart';
import '../models/waste_item.dart';
import '../quiz/quiz_bank.dart';
import '../quiz/quiz_levels.dart';
import '../quiz/quiz_question.dart';
import '../quiz/quiz_repository.dart';
import 'local_sorting_progress.dart';
import 'published_waste_catalog.dart';

class LevelPresentation {
  const LevelPresentation({this.title, this.difficulty, this.available});

  factory LevelPresentation.parse(Object? value) {
    if (value == null) return const LevelPresentation();
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid level presentation.');
    }
    final title = value['title'];
    final difficulty = value['difficulty'];
    final available = value['available'];
    if ((title != null &&
            (title is! String || title.isEmpty || title.runes.length > 120)) ||
        (difficulty != null &&
            (difficulty is! String ||
                difficulty.isEmpty ||
                difficulty.runes.length > 40)) ||
        (available != null && available is! bool)) {
      throw const FormatException('Invalid level presentation.');
    }
    return LevelPresentation(
      title: title as String?,
      difficulty: difficulty as String?,
      available: available as bool?,
    );
  }

  final String? title, difficulty;
  final bool? available;

  LevelDefinition apply(LevelDefinition level) => level.withPresentation(
    title: title,
    difficulty: difficulty,
    available: available,
  );
}

class CampaignPresentation {
  const CampaignPresentation._(this.levels, this.modeAvailability);

  factory CampaignPresentation.parse(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['schema'] != 1 ||
        value['levels'] is! Map<String, dynamic>) {
      throw const FormatException('Incompatible campaign presentation.');
    }
    final levels = value['levels'] as Map<String, dynamic>;
    final modes = value['modes'];
    if (modes != null && modes is! Map<String, dynamic>) {
      throw const FormatException('Invalid campaign mode availability.');
    }
    final availability = <GameMode, bool>{};
    if (modes is Map<String, dynamic>) {
      for (final mode in GameMode.values) {
        if (!modes.containsKey(mode.name)) continue;
        final available = modes[mode.name];
        if (available is! bool) {
          throw const FormatException('Invalid campaign mode availability.');
        }
        availability[mode] = available;
      }
    }
    return CampaignPresentation._(
      levels.map((id, fields) => MapEntry(id, LevelPresentation.parse(fields))),
      availability,
    );
  }

  final Map<String, LevelPresentation> levels;
  final Map<GameMode, bool> modeAvailability;
}

AndroidSortingProgressStorage _campaignPresentationCache(String restUrl) =>
    AndroidSortingProgressStorage(
      'campaign-presentation-${Uri.parse(restUrl).host}',
    );

Future<CampaignPresentation?> _readCachedCampaignPresentation(
  AndroidSortingProgressStorage cache,
) async {
  try {
    final saved = await cache.read();
    return saved == null ? null : CampaignPresentation.parse(jsonDecode(saved));
  } catch (_) {
    return null;
  }
}

Future<CampaignPresentation?> loadCampaignPresentation() async {
  final client = mobileSupabase;
  if (client == null) return null;
  final cache = _campaignPresentationCache(client.rest.url);
  try {
    final response = await client
        .rpc('ecosort_campaign_presentation')
        .timeout(const Duration(seconds: 4));
    final presentation = CampaignPresentation.parse(response);
    try {
      await cache.write(jsonEncode(response));
    } on Exception {
      // The approved data is still usable for this lobby.
    }
    return presentation;
  } catch (_) {
    return _readCachedCampaignPresentation(cache);
  }
}

class CampaignConfiguration {
  const CampaignConfiguration._(
    this.version,
    this.rules,
    this.xp,
    this.quizVersion,
    this.presentation,
    this._plan,
    this._questions,
  );

  factory CampaignConfiguration.parse(
    Object? value,
    String levelId,
    String mode,
  ) {
    if (value is! Map<String, dynamic> ||
        value['schema'] != 1 ||
        value['mode'] != mode ||
        value['levelId'] != levelId) {
      throw const FormatException('Incompatible campaign release.');
    }
    final version = value['version'] as int?;
    final rules = value['rules'] as Map<String, dynamic>?;
    if (version != null) {
      if (version < 2 ||
          rules == null ||
          value['xp'] is! int ||
          (value['xp'] as int) < 0 ||
          (value['xp'] as int) > 1000) {
        throw const FormatException('Invalid level version.');
      }
      _number(rules, 'lives', 1, 10);
      _number(rules, 'score', 0, 15000);
      _number(rules, 'accuracy', 0, 100);
      if (rules['seconds'] != null || mode != 'quiz') {
        _number(rules, 'seconds', 10, 300);
      }
      if (mode == 'catcher') {
        _number(rules, 'minimumProcessed', 1, 100);
        _number(rules, 'spawnInterval', 250, 10000);
        _number(rules, 'fallingSpeed', .03, 1);
        _thresholds(rules);
      } else {
        _number(rules, 'minimumCorrect', 1, 20);
      }
      if (rules['configuredItems'] case final List ids) {
        if (ids.isEmpty ||
            ids.any((id) => id is! String) ||
            ids.length != ids.toSet().length) {
          throw const FormatException('Invalid item pool.');
        }
      } else if (rules['configuredItems'] != null) {
        throw const FormatException('Invalid item pool.');
      }
    } else if (rules != null) {
      throw const FormatException('Missing level version.');
    }
    final quizVersion = value['quizVersion'] as int?;
    final ids = value['plan'];
    final updates = value['questions'];
    final config = CampaignConfiguration._(
      version,
      rules,
      value['xp'] as int?,
      quizVersion,
      LevelPresentation.parse(value['presentation']),
      ids == null ? null : List<String>.from(ids as List),
      updates == null ? const {} : Map<String, dynamic>.from(updates as Map),
    );
    if (quizVersion == null && ids != null) {
      throw const FormatException('Missing quiz release version.');
    }
    if (quizVersion != null) {
      final quiz = quizLevelFor(levelId);
      if (quizVersion < 1 ||
          mode != 'quiz' ||
          quiz == null ||
          ids is! List ||
          ids.length != quiz.slots.length ||
          ids.length != ids.toSet().length) {
        throw const FormatException('Incompatible quiz plan.');
      }
      config.quizRounds(config.quizSettings(quiz), Random(0));
    }
    return config;
  }

  final int? version;
  final Map<String, dynamic>? rules;
  final int? xp, quizVersion;
  final LevelPresentation presentation;
  final List<String>? _plan;
  final Map<String, dynamic> _questions;

  static num _number(Map<String, dynamic> rules, String key, num min, num max) {
    final value = rules[key];
    if (value is! num ||
        !value.isFinite ||
        value < min ||
        value > max ||
        (key != 'accuracy' && key != 'fallingSpeed' && value is! int)) {
      throw FormatException('Invalid $key setting.');
    }
    return value;
  }

  static List<StarThreshold> _thresholds(Map<String, dynamic> rules) {
    final values = rules['stars'] as List;
    if (values.length != 3) throw const FormatException('Invalid stars.');
    return [
      for (final row in values.cast<List>())
        StarThreshold(row[0] as int, (row[1] as num).toDouble(), row[2] as int),
    ];
  }

  List<WasteItemDefinition>? filterPool(List<WasteItemDefinition> items) {
    final required = rules?['configuredItems'] as List?;
    if (required == null) return items;
    final selected = items.where((item) => required.contains(item.id)).toList();
    return selected.length == required.length ? selected : null;
  }

  LevelSettings catcherSettings(LevelSettings original) {
    final config = rules;
    if (config == null) return original;
    return LevelSettings(
      timeLimitSeconds: config['seconds'] as int,
      targetScore: config['score'] as int,
      requiredAccuracyPercent: (config['accuracy'] as num).toDouble(),
      startingLives: config['lives'] as int,
      fallingSpeed: (config['fallingSpeed'] as num).toDouble(),
      fallingSpeedLabel: original.fallingSpeedLabel,
      spawn: SpawnRules(
        Duration(milliseconds: config['spawnInterval'] as int),
        original.spawn!.maxActive,
      ),
      minimumProcessed: config['minimumProcessed'] as int,
      wasteItemIds: original.wasteItemIds,
      scoring: original.scoring,
      starThresholds: _thresholds(config),
      xpReward: xp,
      endWhenObjectivesMet: original.endWhenObjectivesMet,
    );
  }

  MazeLevel mazeSettings(MazeLevel original) {
    final config = rules;
    if (config == null) return original;
    return MazeLevel(
      definition: presentation.apply(original.definition),
      seed: original.seed,
      columns: original.columns,
      rows: original.rows,
      materials: original.materials,
      itemIds: original.itemIds,
      requiredCorrect: config['minimumCorrect'] as int,
      seconds: config['seconds'] as int,
      lives: config['lives'] as int,
      targetScore: config['score'] as int,
      accuracy: (config['accuracy'] as num).toInt(),
      rewardXp: xp!,
      extraPassages: original.extraPassages,
      scoring: original.scoring,
    );
  }

  QuizLevel quizSettings(QuizLevel original) {
    final config = rules;
    if (config == null) return original;
    return QuizLevel(
      definition: presentation.apply(original.definition),
      slots: original.slots,
      minimumCorrect: config['minimumCorrect'] as int,
      minimumAccuracy: (config['accuracy'] as num).toInt(),
      target: config['score'] as int,
      energy: config['lives'] as int,
      xp: xp!,
      seconds: config['seconds'] as int?,
      rules: original.rules,
      partialScores: original.partialScores,
    );
  }

  List<QuizRound>? quizRounds(QuizLevel level, Random random) {
    final plan = _plan;
    if (plan == null) return null;
    final rounds = [
      for (final id in plan)
        if (_questions[id] case final Map<String, dynamic> entry)
          _publishedRound(id, entry, random)
        else
          defaultQuizRepository.practice(id, random),
    ];
    for (final (index, round) in rounds.indexed) {
      final slot = level.slots[index];
      final question = round.question;
      if (question.kind != slot.kind ||
          (slot.topic != null && question.topic != slot.topic) ||
          (slot.tag != null && question.tag != slot.tag)) {
        throw const FormatException(
          'Question conflicts with the mission recipe.',
        );
      }
    }
    return rounds;
  }
}

QuizRound _publishedRound(
  String id,
  Map<String, dynamic> entry,
  Random random,
) {
  final record = entry['record'] as Map<String, dynamic>;
  final data = record['task'] as Map<String, dynamic>;
  final type = QuizKind.values
      .where((kind) => kind.name == record['kind'])
      .firstOrNull;
  final topic = QuizTopic.values
      .where((topic) => topic.name == record['topic'])
      .firstOrNull;
  if (type == null || topic == null) {
    throw const FormatException('Unsupported question.');
  }
  List<QuizOption> options(String field) => [
    for (final row in (data[field] as List).cast<Map>())
      QuizOption(row['id'] as String, row['label'] as String),
  ];
  final task = switch (type) {
    QuizKind.matching => MatchTask(
      options('options'),
      Map<String, String>.from(data['answers'] as Map),
      materials: data['materials'] == true,
    ),
    QuizKind.sequence => SequenceTask(
      options('steps'),
      (data['acceptedOrders'] as List).map(
        (order) => List<String>.from(order as List),
      ),
    ),
    _ => ChoiceTask(options('options'), data['answer'] as String),
  };
  if (!task.accepts(task.answerKey)) {
    throw const FormatException('Invalid published answer key.');
  }
  final specimens = <String, WasteItemDefinition>{};
  for (final row in (entry['specimens'] as Map<String, dynamic>).entries) {
    final item = publishedWasteItem(row.key, row.value as Map<String, dynamic>);
    if (item == null) {
      throw const FormatException('Unsupported question specimen.');
    }
    specimens[item.id] = item;
  }
  final picture = record['image'] as String?;
  final art = picture != null && Uri.tryParse(picture)?.scheme == 'https'
      ? picture
      : localQuizQuestions
            .where((question) => question.id == id)
            .firstOrNull
            ?.art;
  return QuizRound(
    QuizQuestion(
      id: id,
      kind: type,
      topic: topic,
      difficulty: record['difficulty'] as int,
      prompt: record['prompt'] as String,
      explanation: record['explanation'] as String,
      task: task,
      version: entry['version'] as int,
      itemId: record['itemId'] as String?,
      tag: record['tag'] as String?,
      art: art,
    ),
    specimens,
    random,
  );
}

Future<CampaignConfiguration?> loadCampaignConfiguration(
  String levelId,
  String mode,
) async {
  final client = mobileSupabase;
  if (client == null) return null;
  final account = client.auth.currentUser?.id;
  final audience = mode == 'quiz'
      ? (account == null ? '-guest' : '-signed-in')
      : '';
  final cache = AndroidSortingProgressStorage(
    'config-${Uri.parse(client.rest.url).host}-$mode$audience-$levelId',
  );
  bool sameAudience() =>
      mode != 'quiz' || client.auth.currentUser?.id == account;
  CampaignConfiguration compatible(Object? data) {
    final config = CampaignConfiguration.parse(data, levelId, mode);
    if (config.quizVersion != null && account == null) {
      throw const FormatException('Quiz release requires a player session.');
    }
    return config;
  }

  try {
    final data = await client
        .rpc('ecosort_campaign_config', params: {'level_key': levelId})
        .timeout(const Duration(seconds: 4));
    if (!sameAudience()) return null;
    final config = compatible(data);
    try {
      await cache.write(jsonEncode(data));
    } on Exception {
      // The verified release remains usable even if the cache cannot be written.
    }
    return sameAudience() ? config : null;
  } catch (_) {
    final presentation = await _readCachedCampaignPresentation(
      _campaignPresentationCache(client.rest.url),
    );
    if (!sameAudience()) return null;
    final gameMode = GameMode.values.asNameMap()[mode];
    if (presentation?.modeAvailability[gameMode] == false) {
      return CampaignConfiguration.parse({
        'schema': 1,
        'levelId': levelId,
        'mode': mode,
        'presentation': {'available': false},
      }, levelId, mode);
    }
    try {
      final cached = await cache.read();
      return cached == null || !sameAudience()
          ? null
          : compatible(jsonDecode(cached));
    } catch (_) {
      return null;
    }
  }
}
