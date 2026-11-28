import 'level_definition.dart';
import 'maze_material.dart';

final class WasteItemDefinition {
  const WasteItemDefinition(
    this.id,
    this.name,
    this.category,
    this.explanation, {
    this.difficulty = 1,
    this.enabled = true,
    this.assetOverride,
    this.recognitionTip,
    this.disposalMethod,
    this.environmentalImpact,
    this.handlingPrecaution,
    this.mazeMaterial,
  });

  final String id;
  final String name;
  final WasteClassification category;
  final String explanation;
  final int difficulty;
  final bool enabled;
  final String? assetOverride;
  final String? recognitionTip;
  final String? disposalMethod;
  final String? environmentalImpact;
  final String? handlingPrecaution;
  final MazeMaterial? mazeMaterial;

  String get asset => assetOverride ?? 'assets/art/waste/$id.webp';
}
