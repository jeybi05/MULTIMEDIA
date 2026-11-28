final class SortingReceipt {
  const SortingReceipt(
    this.id,
    this.levelId,
    this.score,
    this.stars,
    this.completed,
    this.at,
    this.xp, [
    this.result = const {},
  ]);

  factory SortingReceipt.fromJson(Map<String, dynamic> v) => SortingReceipt(
    v['id'] as String,
    v['levelId'] as String,
    v['score'] as int,
    v['stars'] as int,
    v['completed'] as bool,
    DateTime.parse(v['at'] as String),
    v['xp'] as int,
    (v['result'] as Map<String, dynamic>?) ?? const {},
  );

  final String id;
  final String levelId;
  final int score;
  final int stars;
  final bool completed;
  final DateTime at;
  final int xp;
  final Map<String, Object?> result;

  Map<String, Object?> toJson() => {
    'id': id,
    'levelId': levelId,
    'score': score,
    'stars': stars,
    'completed': completed,
    'at': at.toIso8601String(),
    'xp': xp,
    'result': result,
  };
}
