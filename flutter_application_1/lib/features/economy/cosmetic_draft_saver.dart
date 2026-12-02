import 'dart:convert';

import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';

import 'cosmetic_image_engine.dart';

typedef CosmeticAssetUpload = Future<void> Function(
  String path,
  ProcessedCosmeticImage image,
);
typedef CosmeticDraftCommit = Future<int> Function(CosmeticManifest manifest);

/// Lives for one editor session. Uploaded files and a possibly committed
/// candidate can be retried without replacing the last saved manifest.
class CosmeticDraftSaver {
  CosmeticDraftSaver({
    required this.newPath,
    required this.upload,
    required this.commit,
  });

  final String Function(String extension) newPath;
  final CosmeticAssetUpload upload;
  final CosmeticDraftCommit commit;
  final _paths = <(String, String), String>{};
  final _uploaded = <String>{};

  Future<int> save({
    required String cosmeticId,
    required CosmeticMode mode,
    required Map<CosmeticAssetSlot, ProcessedCosmeticImage> files,
    Map<CosmeticAssetSlot, CosmeticAssetReference> savedSlots = const {},
    CosmeticAssetReference? savedCover,
    ProcessedCosmeticImage? cover,
    CosmeticManifest? previous,
    String? accent,
    void Function(int done, int total)? onProgress,
  }) async {
    final pending = <String, ProcessedCosmeticImage>{};
    CosmeticAssetReference prepare(String slot, ProcessedCosmeticImage image) {
      final path = _paths.putIfAbsent((
        slot,
        image.hash,
      ), () => newPath(image.extension));
      if (!_uploaded.contains(path)) pending[path] = image;
      return image.reference(path);
    }

    final runtime = {
      for (final slot in CosmeticAssetSlot.values)
        if (files[slot] case final image?)
          slot: prepare(slot.name, image)
        else
          slot: ?savedSlots[slot],
    };
    final next = CosmeticManifest(
      cosmeticId: cosmeticId,
      category: mode.category,
      assetRevision: (previous?.assetRevision ?? 0) + 1,
      mode: mode,
      runtime: runtime,
      thumbnail: cover == null ? savedCover : prepare('thumbnail', cover),
      accent: accent,
      fallbackId: mode == CosmeticMode.binsSingle ? 'bins-classic' : null,
      validation: CosmeticValidation.browserChecked,
    );
    Map<String, Object> comparable(CosmeticManifest manifest) =>
        manifest.toJson()
          ..remove('asset_revision')
          ..remove('review_revision')
          ..remove('validation');
    final chosen =
        previous != null &&
            jsonEncode(_ordered(comparable(previous))) ==
                jsonEncode(_ordered(comparable(next)))
        ? previous
        : next;
    if (CosmeticManifest.parse(
          chosen.toJson(),
          id: cosmeticId,
          category: mode.category,
        ) ==
        null) {
      throw const FormatException(
        'Complete the required artwork slots and renderer settings before saving.',
      );
    }
    var done = 0;
    onProgress?.call(done, pending.length);
    for (final entry in pending.entries) {
      await upload(entry.key, entry.value);
      _uploaded.add(entry.key);
      onProgress?.call(++done, pending.length);
    }
    return commit(chosen);
  }
}

Object? _ordered(Object? value) {
  if (value is! Map<String, Object>) return value;
  final keys = value.keys.toList()..sort();
  return {for (final key in keys) key: _ordered(value[key])};
}
