import 'package:flutter/material.dart';

import 'economy_account.dart';
import 'player_progression.dart';

enum EquipmentSlot {
  catcherBinSkin('Trash Bin Skins', 'Waste Catcher bins', Icons.delete_outline),
  catcherBackground(
    'Catcher Backgrounds',
    'Waste Catcher arena',
    Icons.landscape_outlined,
  ),
  mazeTheme('Maze Themes', 'Living Maze board', Icons.grid_view_rounded),
  mascotOutfit(
    'Mascot Outfits',
    'Your turtle companion',
    Icons.checkroom_rounded,
  ),
  mascotAccessory(
    'Mascot Accessories',
    'Companion portrait frames',
    Icons.eco_outlined,
  ),
  playerAvatar(
    'Player Avatars',
    'Your explorer portrait',
    Icons.person_outline,
  ),
  avatarBorder(
    'Avatar Borders',
    'Explorer portrait frame',
    Icons.shield_outlined,
  ),
  profileBanner(
    'Profile Banners',
    'Player Record header',
    Icons.image_outlined,
  ),
  playerTitle(
    'Player Titles',
    'Player Record identity',
    Icons.military_tech_outlined,
  );

  const EquipmentSlot(this.label, this.use, this.icon);
  final String label, use;
  final IconData icon;
}

enum CosmeticRarity {
  common('Common', Color(0xffb7dbdf)),
  uncommon('Uncommon', Color(0xffa3ec78)),
  rare('Rare', Color(0xff7cceff)),
  epic('Epic', Color(0xffd6adff)),
  legendary('Legendary', Color(0xffffcd6c));

  const CosmeticRarity(this.label, this.tint);
  final String label;
  final Color tint;
}

class CosmeticItem {
  const CosmeticItem(
    this.id,
    this.name,
    this.slot,
    this.rarity, {
    this.price,
    this.included = false,
    this.art,
    this.color,
    this.unlock,
    this.description = '',
    this.offerArt,
  });
  final String id, name;
  final EquipmentSlot slot;
  final CosmeticRarity rarity;
  final int? price;
  final bool included;
  final String? art, unlock;
  final String description;
  final String? offerArt;
  final Color? color;

  String get requirement => included
      ? 'Included with EcoSort'
      : unlock ?? (price == null ? 'Expedition reward' : '$price EcoCoins');
}

const homeArt = 'assets/art/home/';
const gearArt = 'assets/art/gear/';
const classicMascot = 'assets/mascot/explorer.png';
const legacyAvatars = <String, String>{
  'mika': 'assets/art/mika.webp',
  'kai': 'assets/art/profile/avatar_kai.jpg',
  'amara': 'assets/art/profile/avatar_amara.jpg',
  'mateo': 'assets/art/profile/avatar_mateo.jpg',
  'lin': 'assets/art/profile/avatar_lin.jpg',
};

const _common = CosmeticRarity.common;
const _uncommon = CosmeticRarity.uncommon;
const _rare = CosmeticRarity.rare;
const _epic = CosmeticRarity.epic;
const _legendary = CosmeticRarity.legendary;

final cosmeticCatalog = <CosmeticItem>[
  const CosmeticItem(
    'bins-classic',
    'Classic Trash Bins',
    EquipmentSlot.catcherBinSkin,
    _common,
    included: true,
  ),
  const CosmeticItem(
    'bins-nature',
    'Nature Collection',
    EquipmentSlot.catcherBinSkin,
    _uncommon,
    price: 500,
  ),
  const CosmeticItem(
    'bins-tech',
    'Smart Tech Collection',
    EquipmentSlot.catcherBinSkin,
    _rare,
    price: 1500,
  ),
  const CosmeticItem(
    'bins-gold',
    'Golden Collection',
    EquipmentSlot.catcherBinSkin,
    _legendary,
    price: 3000,
  ),
  const CosmeticItem(
    'arena-classic',
    'Tropical Outpost',
    EquipmentSlot.catcherBackground,
    _common,
    included: true,
    art: 'assets/art/arena/shaft.webp',
  ),
  const CosmeticItem(
    'arena-rainforest',
    'Rainforest Sanctuary',
    EquipmentSlot.catcherBackground,
    _uncommon,
    price: 800,
    art: '${gearArt}arena-rainforest.jpg',
  ),
  const CosmeticItem(
    'arena-future',
    'Future Eco City',
    EquipmentSlot.catcherBackground,
    _rare,
    price: 1500,
    art: '${gearArt}arena-future.jpg',
  ),
  const CosmeticItem(
    'arena-midnight',
    'Midnight Expedition',
    EquipmentSlot.catcherBackground,
    _epic,
    price: 2000,
    art: '${gearArt}arena-midnight.jpg',
  ),
  const CosmeticItem(
    'arena-ocean',
    'Ocean Research Station',
    EquipmentSlot.catcherBackground,
    _legendary,
    price: 2500,
    art: '${gearArt}arena-ocean.jpg',
  ),
  const CosmeticItem(
    'maze-classic',
    'Classic Garden Maze',
    EquipmentSlot.mazeTheme,
    _common,
    included: true,
    color: Color(0xff28471f),
  ),
  const CosmeticItem(
    'maze-ancient',
    'Ancient Forest Maze',
    EquipmentSlot.mazeTheme,
    _uncommon,
    price: 1000,
    color: Color(0xff546829),
  ),
  const CosmeticItem(
    'maze-lab',
    'Eco Laboratory Maze',
    EquipmentSlot.mazeTheme,
    _rare,
    price: 1800,
    color: Color(0xff295761),
  ),
  const CosmeticItem(
    'maze-ocean',
    'Ocean Sanctuary Maze',
    EquipmentSlot.mazeTheme,
    _epic,
    price: 2500,
    color: Color(0xff336e82),
  ),
  const CosmeticItem(
    'maze-emerald',
    'Emerald Nature Reserve',
    EquipmentSlot.mazeTheme,
    _legendary,
    price: 3000,
    color: Color(0xff277b46),
  ),
  const CosmeticItem(
    'mascot-classic',
    'Classic Explorer',
    EquipmentSlot.mascotOutfit,
    _common,
    included: true,
    art: classicMascot,
  ),
  const CosmeticItem(
    'mascot-ocean',
    'Ocean Explorer',
    EquipmentSlot.mascotOutfit,
    _rare,
    price: 1500,
    art: '${gearArt}mascot-ocean.png',
  ),
  const CosmeticItem(
    'mascot-rainforest',
    'Rainforest Guardian',
    EquipmentSlot.mascotOutfit,
    _epic,
    price: 2000,
    art: '${gearArt}mascot-rainforest.png',
  ),
  const CosmeticItem(
    'mascot-coastal',
    'Coastal Researcher',
    EquipmentSlot.mascotOutfit,
    _epic,
    price: 2500,
    art: '${gearArt}mascot-coastal.png',
  ),
  // Complete outfit art contains its own accessories.
  for (final entry in legacyAvatars.entries)
    CosmeticItem(
      entry.key,
      '${entry.key[0].toUpperCase()}${entry.key.substring(1)}',
      EquipmentSlot.playerAvatar,
      _common,
      included: true,
      art: entry.value,
    ),
  const CosmeticItem(
    'avatar-ranger',
    'Botanical Ranger Portrait',
    EquipmentSlot.playerAvatar,
    _rare,
    price: 900,
    art: '${gearArt}avatar-ranger.jpg',
  ),
  const CosmeticItem(
    'avatar-ecologist',
    'Master Ecologist Portrait',
    EquipmentSlot.playerAvatar,
    _epic,
    unlock: 'Master Recycler honor',
    art: '${gearArt}avatar-ecologist.jpg',
  ),
  const CosmeticItem(
    'border-classic',
    'Classic Explorer',
    EquipmentSlot.avatarBorder,
    _common,
    included: true,
    color: Color(0xfff3b750),
  ),
  const CosmeticItem(
    'border-emerald',
    'Emerald',
    EquipmentSlot.avatarBorder,
    _uncommon,
    price: 300,
    color: Color(0xff62e6a3),
  ),
  const CosmeticItem(
    'border-sapphire',
    'Sapphire',
    EquipmentSlot.avatarBorder,
    _rare,
    price: 500,
    color: Color(0xff71c5ff),
  ),
  const CosmeticItem(
    'border-amethyst',
    'Amethyst',
    EquipmentSlot.avatarBorder,
    _epic,
    price: 800,
    color: Color(0xffd29cff),
  ),
  const CosmeticItem(
    'border-golden',
    'Golden',
    EquipmentSlot.avatarBorder,
    _epic,
    price: 1500,
    color: Color(0xffffd565),
  ),
  const CosmeticItem(
    'border-legendary',
    'Legendary',
    EquipmentSlot.avatarBorder,
    _legendary,
    price: 3000,
    color: Color(0xfff5e1a5),
  ),
  const CosmeticItem(
    'banner-tropical',
    'Tropical Expedition',
    EquipmentSlot.profileBanner,
    _common,
    included: true,
    art: 'assets/art/profile/hq_hero.jpg',
  ),
  const CosmeticItem(
    'banner-rainforest',
    'Rainforest Sanctuary',
    EquipmentSlot.profileBanner,
    _uncommon,
    price: 550,
    art: 'assets/art/maze/living-maze.jpg',
  ),
  const CosmeticItem(
    'banner-ocean',
    'Ocean Guardian',
    EquipmentSlot.profileBanner,
    _rare,
    price: 750,
    art: '${homeArt}lagoon.jpg',
  ),
  const CosmeticItem(
    'banner-lab',
    'Environmental Laboratory',
    EquipmentSlot.profileBanner,
    _epic,
    price: 1100,
    art: 'assets/art/arena/inspection_lab.jpg',
  ),
  const CosmeticItem(
    'title-none',
    'No cosmetic title',
    EquipmentSlot.playerTitle,
    _common,
    included: true,
  ),
  const CosmeticItem(
    'title-forest',
    'Forest Defender',
    EquipmentSlot.playerTitle,
    _uncommon,
    price: 300,
  ),
  const CosmeticItem(
    'title-ocean',
    'Ocean Protector',
    EquipmentSlot.playerTitle,
    _rare,
    price: 650,
  ),
  const CosmeticItem(
    'title-sorter',
    'Sorting Specialist',
    EquipmentSlot.playerTitle,
    _rare,
    unlock: 'Sorting Depot achievement reward',
  ),
  const CosmeticItem(
    'title-pathfinder',
    'Maze Pathfinder',
    EquipmentSlot.playerTitle,
    _rare,
    unlock: 'Living Maze achievement reward',
  ),
  const CosmeticItem(
    'title-scholar',
    'Eco Scholar',
    EquipmentSlot.playerTitle,
    _rare,
    unlock: 'Field Laboratory achievement reward',
  ),
  const CosmeticItem(
    'title-master',
    'Master Recycler',
    EquipmentSlot.playerTitle,
    _legendary,
    unlock: 'Master Recycler honor',
  ),
  for (final entry in levelRewards.entries)
    CosmeticItem(
      entry.value.$1,
      entry.value.$2,
      switch (entry.key) {
        2 || 18 => EquipmentSlot.avatarBorder,
        3 => EquipmentSlot.playerAvatar,
        12 => EquipmentSlot.profileBanner,
        _ => EquipmentSlot.mascotOutfit,
      },
      entry.key >= 15 ? _legendary : _rare,
      unlock: 'Reach Level ${entry.key}',
      art: switch (entry.key) {
        2 || 18 => null,
        12 => 'assets/art/leaderboard/records_hall_hero.jpg',
        3 => '${gearArt}avatar-diver.jpg',
        _ => '$gearArt${entry.value.$1}.png',
      },
      color: entry.key == 2 ? const Color(0xffbdd892) : const Color(0xffadf3ce),
    ),
];

final itemsById = {for (final item in cosmeticCatalog) item.id: item};

CosmeticItem? equippedCosmetic(EcoAccount? account, EquipmentSlot slot) {
  final item = itemsById[account?.equipped[slot.name]];
  if (item == null || item.slot != slot) return null;
  return item.included ||
          account!.owned.containsKey(item.id) ||
          account.includedItems.contains(item.id)
      ? item
      : null;
}

CosmeticItem? defaultCosmetic(EquipmentSlot slot) => cosmeticCatalog
    .where((item) => item.slot == slot && item.included)
    .firstOrNull;
