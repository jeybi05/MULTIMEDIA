const ranks = <int, String>{
  1: 'Eco Rookie',
  3: 'Eco Explorer',
  6: 'Waste Specialist',
  9: 'Nature Guardian',
  13: 'Earth Protector',
  17: 'Eco Champion',
  21: 'Eco Legend',
};

Map<int, String> parseRankNames(Object? value) {
  if (value is! Map) return const {};
  return {
    for (final level in ranks.keys)
      if (value['$level'] case final String name
          when name == name.trim() &&
              name.runes.length >= 2 &&
              name.runes.length <= 32 &&
              !_invalidRankCharacters.hasMatch(name))
        level: name,
  };
}

final _invalidRankCharacters = RegExp(r'[\x00-\x1f\x7f<>]');

String rankForLevel(int level, {Map<int, String> names = const {}}) {
  final rank = ranks.entries.lastWhere(
    (rank) => level >= rank.key,
    orElse: () => ranks.entries.first,
  );
  return names[rank.key] ?? rank.value;
}

const levelRewards = <int, (String, String)>{
  2: ('border-explorer', 'Explorer Profile Border'),
  3: ('avatar-diver', 'Coastal Diver Portrait'),
  5: ('mascot-forest', 'Forest Ranger'),
  7: ('mascot-ocean-guardian', 'Ocean Guardian'),
  9: ('mascot-scientist', 'Eco Scientist'),
  12: ('banner-expedition', 'Golden Expedition Banner'),
  15: ('mascot-golden-protector', 'Golden Protector'),
  18: ('border-aurora', 'Aurora Profile Border'),
  21: ('mascot-legend', 'Legendary Guardian'),
};

class LevelCelebration {
  const LevelCelebration(this.previous, this.current, this.coins);
  final int previous, current, coins;
  Iterable<String> get rewards => levelRewards.entries
      .where((entry) => entry.key > previous && entry.key <= current)
      .map((entry) => entry.value.$2);
}
