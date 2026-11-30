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
  priceChanged,
}

class EcoStore {
  const EcoStore(this.progress);
  final LocalSortingProgress progress;

  bool get shared => progress.ecoPlayer != null;

  Future<EcoAccount> load() async {
    if (shared) {
      if (progress.ecoGateway == null) throw StateError('Wallet unavailable.');
      await progress.refreshEco();
    }
    return (await progress.readEconomy())!;
  }

  Iterable<CosmeticItem> get catalog {
    if (!shared) return cosmeticCatalog;
    final level = progress.confirmedEco?['level'] as int? ?? 1;
    return [
      for (final row
          in (progress.confirmedEco?['catalog'] as List? ?? const [])
              .whereType<Map>())
        if (itemsById[row['id']] case final item?)
          if (row['category'] == item.slot.name &&
              row['name'] is String &&
              row['description'] is String &&
              row['min_level'] is int &&
              (row['price'] == null || row['price'] is int))
            CosmeticItem(
              item.id,
              row['name'] as String,
              item.slot,
              item.rarity,
              art: item.art,
              color: item.color,
              description: row['description'] as String,
              offerArt: switch (row['art']) {
                final String object => progress.ecoGateway?.artworkUrl(object),
                _ => null,
              },
              included: row['included'] == true,
              price:
                  row['status'] == 'published' &&
                      row['available'] == true &&
                      (row['min_level'] as int) <= level
                  ? row['price'] as int?
                  : null,
              unlock: (row['min_level'] as int) > level
                  ? 'Reach Level ${row['min_level']}'
                  : item.unlock,
            ),
    ];
  }

  CosmeticItem? offer(String id) =>
      catalog.where((item) => item.id == id).firstOrNull;

  bool owns(EcoAccount account, CosmeticItem item) =>
      item.included || account.owned.containsKey(item.id);

  CosmeticItem? selected(
    EcoAccount account,
    EquipmentSlot slot, {
    String? legacyAvatarId,
  }) {
    final equippedId = account.equipped[slot.name];
    final item = equippedId == null ? null : offer(equippedId);
    if (item != null && item.slot == slot && owns(account, item)) return item;
    if (slot == EquipmentSlot.playerAvatar && legacyAvatarId != null) {
      return itemsById[legacyAvatarId] ?? defaultCosmetic(slot);
    }
    return defaultCosmetic(slot);
  }

  Future<EcoChange> buy(String id, {int? expectedPrice}) async {
    if (progress.ecoPlayer case final player?) {
      if (expectedPrice == null) return EcoChange.unavailable;
      return EcoChange.values.byName(
        await progress.ecoGateway!.buy(player, id, expectedPrice),
      );
    }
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
    if (progress.ecoPlayer case final player?) {
      final status = EcoChange.values.byName(
        await progress.ecoGateway!.equip(player, slot.name, id),
      );
      if (status == EcoChange.success && id != null) await see(id);
      return status;
    }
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
    if (shared) {
      await progress.rememberSharedCosmetic(itemId);
      return;
    }
    await progress.changeEconomy((account, _) {
      if (account.owned.containsKey(itemId)) {
        account.seenItems.add(itemId);
      }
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
