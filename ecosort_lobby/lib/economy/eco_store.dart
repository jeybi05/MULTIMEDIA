import '../data/local_sorting_progress.dart';
import 'cosmetic_catalog.dart';
import 'economy_account.dart';

enum EcoChange {
  success,
  unavailable,
  alreadyOwned,
  insufficient,
  notOwned,
  wrongSlot,
}

class EcoStore {
  const EcoStore(this.progress);
  final LocalSortingProgress progress;

  Future<EcoAccount> load() async => (await progress.readEconomy())!;

  bool owns(EcoAccount account, CosmeticItem item) =>
      item.included || account.owned.containsKey(item.id);

  CosmeticItem? selected(
    EcoAccount account,
    EquipmentSlot slot, {
    String? legacyAvatarId,
  }) {
    final item = itemsById[account.equipped[slot.name]];
    if (item != null && item.slot == slot && owns(account, item)) return item;
    if (slot == EquipmentSlot.playerAvatar && legacyAvatarId != null) {
      return itemsById[legacyAvatarId] ?? defaultCosmetic(slot);
    }
    return defaultCosmetic(slot);
  }

  Future<EcoChange> buy(String id) async {
    final item = itemsById[id];
    if (item == null) return EcoChange.unavailable;
    final price = item.price;
    var status = EcoChange.unavailable;
    await progress.changeEconomy((account, _) {
      if (owns(account, item)) {
        status = EcoChange.alreadyOwned;
      } else if (price != null && price > 0) {
        final at = progress.now().toUtc();
        if (account.post(
          'purchase:$id',
          EcoTransactionType.purchase,
          -price,
          id,
          item.name,
          at,
        )) {
          account.owned[id] = CosmeticOwnership('Eco Shop', at);
          status = EcoChange.success;
        } else {
          status = EcoChange.insufficient;
        }
      }
    });
    return status;
  }

  Future<EcoChange> equip(EquipmentSlot slot, String? id) async {
    final item = itemsById[id];
    if (id != null && item?.slot != slot) return EcoChange.wrongSlot;
    var status = EcoChange.success;
    await progress.changeEconomy((account, _) {
      if (item == null) {
        account.equipped.remove(slot.name);
      } else if (owns(account, item)) {
        account.equipped[slot.name] = item.id;
        account.seenItems.add(item.id);
      } else {
        status = EcoChange.notOwned;
      }
    });
    return status;
  }

  Future<void> see(String itemId) async {
    await progress.changeEconomy((account, _) {
      if (account.owned.containsKey(itemId)) account.seenItems.add(itemId);
    });
  }
}

List<CosmeticItem> filterCosmetics(
  Iterable<CosmeticItem> items, {
  EquipmentSlot? slot,
  CosmeticRarity? rarity,
  String search = '',
}) {
  final query = search.trim().toLowerCase();
  return items
      .where(
        (item) =>
            (slot == null || item.slot == slot) &&
            (rarity == null || item.rarity == rarity) &&
            (item.name.toLowerCase().contains(query) ||
                item.slot.label.toLowerCase().contains(query)),
      )
      .toList();
}
