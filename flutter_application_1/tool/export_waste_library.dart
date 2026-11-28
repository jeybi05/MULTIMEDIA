// ignore_for_file: avoid_relative_lib_imports
import 'dart:convert';
import 'dart:io';

import '../../ecosort_lobby/lib/data/mock_waste_catalog.dart';
import '../../ecosort_lobby/lib/guide/data/archive_catalog_data.dart';

void main() {
  const output = 'assets/expedition/games';
  Directory('$output/waste').createSync(recursive: true);
  for (final guide in classificationGuides.values) {
    File('../ecosort_lobby/${guide.artAsset}')
        .copySync('$output/waste/category-${guide.category.name}.jpg');
  }
  final entries = <Map<String, Object?>>[];
  for (final item in wasteCatalog) {
    final source = File('../ecosort_lobby/${item.asset}');
    final image = source.existsSync()
        ? '$output/waste/${item.id}.${item.asset.split('.').last}'
        : '';
    if (image.isNotEmpty) source.copySync(image);
    entries.add({
      'id': item.id,
      'name': item.name,
      'category': item.category.name,
      'material':
          item.mazeMaterial?.name ?? _otherMaterials[item.id] ?? 'other',
      'description': item.explanation,
      'image': image,
      'notes': [
        item.recognitionTip,
        item.handlingPrecaution,
      ].nonNulls.join('\n'),
      'guidance':
          item.disposalMethod ??
          classificationGuides[item.category]?.disposalGuidance ??
          '',
      'difficulty': item.difficulty,
      'catcher': item.enabled,
      'maze': item.enabled && item.mazeMaterial != null,
      'mazeBin': item.mazeMaterial?.name,
      'guide': item.enabled,
      'status': item.enabled ? 'Published' : 'Archived',
      'revision': 1,
    });
  }
  File('$output/waste_library.json')
      .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(entries));
}

const _otherMaterials = {
  'tissue': 'paper',
  'dirty-pouch': 'plastic',
  'foam': 'plastic',
};
