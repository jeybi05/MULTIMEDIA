import 'dart:convert';
import 'dart:io';

import 'package:ecosort/economy/cosmetic_catalog.dart';
import 'package:ecosort/economy/player_progression.dart';
import 'package:ecosort/models/level_definition.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_arena.dart';
import 'package:ecosort/waste_catcher/gameplay/sorting_board.dart';
import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('audited catalog preserves 51 identities, renderer references and entitlements', () {
    final baseline = jsonDecode(
      File('../packages/ecosort_cosmetics/compatibility_baseline.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final rows = (baseline['items'] as List).cast<Map<String, dynamic>>();
    final categories = baseline['categories'] as Map<String, dynamic>;
    final seed = File('../supabase/migrations/20261130000500_economy.sql')
        .readAsStringSync();
    final seeded = RegExp(
      r"^\('([^']+)','([^']+)','([^']+)',(\d+|null),(true|false),(\d+|null)\)",
      multiLine: true,
    ).allMatches(seed).toList();
    String scalar(Object? value) => value?.toString() ?? 'null';
    expect(rows.length, 51);
    expect(seeded.length, 51);
    expect(itemsById.keys, unorderedEquals(rows.map((row) => row['id'])));
    expect(cosmeticCatalog.length, 51);
    expect(
      CosmeticCategory.values.map((category) => category.name),
      unorderedEquals(categories.keys),
    );
    final seedById = {for (final match in seeded) match[1]: match};
    for (final row in rows) {
      final id = row['id'] as String;
      final item = itemsById[id]!;
      final match = seedById[id]!;
      final contract = categories[row['category']] as Map<String, dynamic>;
      final slots = contract['slots'] as List;
      final runtime = row['runtime'] as Map<String, dynamic>;
      expect(
        [match[2], match[3], match[4], match[5], match[6]],
        [
          for (final key in [
            'category',
            'name',
            'price',
            'included',
            'reward_level',
          ])
            scalar(row[key]),
        ],
        reason: id,
      );
      expect(
        [item.slot.name, item.name, item.price, item.included, item.unlock],
        [
          row['category'],
          row['name'],
          row['price'],
          row['included'],
          row['unlock'],
        ],
        reason: id,
      );
      final color = row['color'] as String?;
      expect(
        item.color?.toARGB32(),
        color == null ? null : int.parse(color),
        reason: id,
      );
      if (item.slot == EquipmentSlot.catcherBinSkin) {
        expect(runtime, {
          for (final category in WasteClassification.values)
            binSlots[category.index].name: bundledBinArtwork(id, category),
        }, reason: id);
      } else {
        expect(runtime, {
          if (item.art != null) slots.single: item.art,
        }, reason: id);
      }
      for (final path in runtime.values) {
        expect(File(path as String).existsSync(), isTrue, reason: path);
      }
      expect(
        File('../flutter_application_1/assets/expedition/shop/$id.png')
            .existsSync(),
        isTrue,
      );
      if (row['reward_level'] case final int level) {
        expect(levelRewards[level], (id, item.name));
      }
      expect(defaultCosmetic(item.slot)?.id, contract['fallback']);
    }
    final honors = File(
      '../supabase/migrations/20261130000600_progress_rewards.sql',
    ).readAsStringSync();
    for (final entry in (baseline['honor_rewards'] as Map).entries) {
      final ids = (entry.value as List).map((id) => "'$id'").join(',');
      expect(honors, contains("when '${entry.key}' then array[$ids]"));
    }
    final bins = categories['catcherBinSkin'] as Map;
    final opening = (bins['opening'] as List).cast<num>();
    for (final category in WasteClassification.values) {
      final rect = SortingGeometry.opening(category);
      expect(
        rect.left,
        closeTo(
          opening[0] + (bins['horizontal_step'] as num) * category.index,
          1e-10,
        ),
      );
      expect(rect.top, closeTo(opening[1], 1e-10));
      expect(rect.width, closeTo(opening[2], 1e-10));
      expect(rect.height, closeTo(opening[3], 1e-10));
    }
  });
}
