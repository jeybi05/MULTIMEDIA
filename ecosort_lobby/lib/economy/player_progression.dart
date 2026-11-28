const ranks = <int, String>{
  1: 'Eco Rookie',
  3: 'Eco Explorer',
  6: 'Waste Specialist',
  9: 'Nature Guardian',
  13: 'Earth Protector',
  17: 'Eco Champion',
  21: 'Eco Legend',
};

String rankForLevel(int level) => ranks.entries
    .lastWhere((rank) => level >= rank.key, orElse: () => ranks.entries.first)
    .value;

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
