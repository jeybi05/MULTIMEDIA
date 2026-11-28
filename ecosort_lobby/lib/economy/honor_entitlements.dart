import '../achievements/data/achievement_catalog.dart';
import '../achievements/models/achievement_models.dart';
import 'economy_account.dart';

int honorCoins(AchievementRarity rarity) => switch (rarity) {
  AchievementRarity.common => 50,
  AchievementRarity.rare => 100,
  AchievementRarity.epic => 175,
  AchievementRarity.legendary => 300,
};

const honorCosmetics = <String, List<String>>{
  'B06': ['title-sorter'],
  'C06': ['title-pathfinder'],
  'D03': ['title-scholar'],
  'H03': ['title-master', 'avatar-ecologist'],
};

void grantHonorEntitlement(
  EcoAccount account,
  Object? raw, {
  bool historical = false,
}) {
  if (raw is! Map) return;
  final definition = achievementCatalog
      .where(
        (item) =>
            item.id == raw['achievementId'] &&
            item.reward?.id == raw['rewardId'],
      )
      .firstOrNull;
  final date = DateTime.tryParse(raw['claimedAt']?.toString() ?? '');
  if (definition == null || date == null) return;
  final reward = definition.reward!;
  account.post(
    'honor:v1:${reward.id}',
    historical ? EcoTransactionType.migration : EcoTransactionType.achievement,
    honorCoins(definition.rarity),
    definition.id,
    definition.title,
    date,
  );
  for (final id in honorCosmetics[definition.id] ?? const []) {
    account.owned.putIfAbsent(
      id,
      () => CosmeticOwnership(definition.title, date),
    );
  }
}
