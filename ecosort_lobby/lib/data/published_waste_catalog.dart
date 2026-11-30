import 'dart:convert';

import '../expedition/supabase_auth_repository.dart';
import '../models/level_definition.dart';
import '../models/maze_material.dart';
import '../models/waste_item.dart';
import 'mock_waste_catalog.dart';
import 'local_sorting_progress.dart';

class PublishedWasteCatalog {
  const PublishedWasteCatalog._(this.version, this._items, this._levels);

  factory PublishedWasteCatalog.fromJson(Map<String, dynamic> json) {
    if (json
        case {
          'schema': 1,
          'version': final int version,
          'items': final Map<String, dynamic> items,
          'levels': final Map<String, dynamic> levels,
        }
        when version > 0) {
      return PublishedWasteCatalog._(version, items, levels);
    }
    throw const FormatException('Incompatible waste catalog.');
  }

  final int version;
  final Map<String, dynamic> _items, _levels;

  List<WasteItemDefinition>? poolFor(
    String levelId, {
    List<MazeMaterial>? materials,
  }) {
    final ids = _levels[levelId];
    if (ids is! List || ids.isEmpty || ids.toSet().length != ids.length) {
      return null;
    }
    final items = <WasteItemDefinition>[];
    for (final id in ids) {
      if (id is! String || _items[id] is! Map<String, dynamic>) return null;
      final record = _items[id] as Map<String, dynamic>;
      final item = publishedWasteItem(id, record);
      if (item == null ||
          (materials == null
              ? record['catcher'] != true
              : record['maze'] != true ||
                    !materials.contains(item.mazeMaterial))) {
        return null;
      }
      items.add(item);
    }
    if (materials != null &&
        !items
            .map((item) => item.mazeMaterial)
            .toSet()
            .containsAll(materials)) {
      return null;
    }
    return List.unmodifiable(items);
  }
}

WasteItemDefinition? publishedWasteItem(
  String id,
  Map<String, dynamic> record,
) {
  if (!RegExp(r'^[a-z0-9][a-z0-9_-]{0,63}$').hasMatch(id)) return null;
  final category = WasteClassification.values
      .where((value) => value.name == record['category'])
      .firstOrNull;
  final material = MazeMaterial.values
      .where((value) => value.name == record['mazeBin'])
      .firstOrNull;
  final bundled = wasteCatalog.where((value) => value.id == id).firstOrNull;
  final path = record['image'];
  final url = path is String ? Uri.tryParse(path) : null;
  final asset =
      url?.scheme == 'https' && url!.host.isNotEmpty && url.userInfo.isEmpty
      ? path as String
      : bundled?.asset;
  if (category == null ||
      asset == null ||
      record['name'] is! String ||
      record['description'] is! String) {
    return null;
  }
  return WasteItemDefinition(
    id,
    record['name'] as String,
    category,
    record['description'] as String,
    difficulty: record['difficulty'] is int ? record['difficulty'] as int : 1,
    mazeMaterial: material,
    assetOverride: asset,
    recognitionTip: record['notes'] is String
        ? record['notes'] as String
        : null,
    disposalMethod: record['guidance'] is String
        ? record['guidance'] as String
        : null,
    handlingPrecaution: bundled?.handlingPrecaution,
  );
}

Future<PublishedWasteCatalog?> loadPublishedWasteCatalog() async {
  final client = mobileSupabase;
  if (client == null) return null;
  final cache = AndroidSortingProgressStorage(
    'waste-catalog-${Uri.parse(client.rest.url).host}',
  );
  PublishedWasteCatalog compatible(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid waste catalog response.');
    }
    return PublishedWasteCatalog.fromJson(data);
  }

  try {
    final response = await client
        .rpc('ecosort_waste_catalog')
        .timeout(const Duration(seconds: 4));
    final catalog = compatible(response);
    try {
      await cache.write(jsonEncode(response));
    } on Exception {
      // The compatible release can still be used for this session.
    }
    return catalog;
  } on Exception {
    try {
      final cached = await cache.read();
      return cached == null ? null : compatible(jsonDecode(cached));
    } on Exception {
      return null;
    }
  }
}
