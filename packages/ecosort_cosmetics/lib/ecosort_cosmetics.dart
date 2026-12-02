library;

enum CosmeticCategory {
  catcherBinSkin,
  catcherBackground,
  mazeTheme,
  mascotOutfit,
  playerAvatar,
  avatarBorder,
  profileBanner,
  playerTitle;

  static CosmeticCategory? parse(Object? value) =>
      values.where((category) => category.name == value).firstOrNull;
}

enum CosmeticMode {
  binsFull,
  binsSingle,
  catcherScenery,
  mazeScenery,
  mascotSprite,
  mascotOverlay,
  portrait,
  frame,
  banner,
  titleText;

  CosmeticCategory get category => switch (this) {
    binsFull || binsSingle => CosmeticCategory.catcherBinSkin,
    catcherScenery => CosmeticCategory.catcherBackground,
    mazeScenery => CosmeticCategory.mazeTheme,
    mascotSprite || mascotOverlay => CosmeticCategory.mascotOutfit,
    portrait => CosmeticCategory.playerAvatar,
    frame => CosmeticCategory.avatarBorder,
    banner => CosmeticCategory.profileBanner,
    titleText => CosmeticCategory.playerTitle,
  };

  bool acceptsSlots(Set<CosmeticAssetSlot> slots) => switch (this) {
    binsFull || binsSingle =>
      slots.length == (this == binsFull ? 4 : 1) &&
          slots.every(binSlots.contains),
    titleText => slots.isEmpty,
    _ => slots.length == 1 && slots.contains(imageSlot),
  };

  CosmeticAssetSlot? get imageSlot => switch (this) {
    catcherScenery || mazeScenery => CosmeticAssetSlot.scenery,
    mascotSprite => CosmeticAssetSlot.sprite,
    mascotOverlay => CosmeticAssetSlot.overlay,
    portrait => CosmeticAssetSlot.portrait,
    frame => CosmeticAssetSlot.frame,
    banner => CosmeticAssetSlot.banner,
    _ => null,
  };

  bool get requiresAlpha => switch (this) {
    binsFull || binsSingle || mascotSprite || mascotOverlay || frame => true,
    _ => false,
  };
}

enum CosmeticAssetSlot {
  green,
  blue,
  amber,
  red,
  scenery,
  sprite,
  overlay,
  portrait,
  frame,
  banner,
}

const binSlots = [
  CosmeticAssetSlot.green,
  CosmeticAssetSlot.blue,
  CosmeticAssetSlot.amber,
  CosmeticAssetSlot.red,
];

/// Fractions of the arena viewport. Artwork and hit targets stay independent.
abstract final class CatcherBinPlacement {
  static const laneWidth = .25;
  static const openingInset = .012;
  static const openingTop = .805;
  static const openingWidth = .226;
  static const openingHeight = .165;
  static const containerBottom = .013;
  static const artworkSideBleed = .004;
  static const artworkTopBleed = .008;
  static const artworkBottomInset = .018;
  static const classicCanvas = 320;
  static const arenaRadius = 20.0;

  static double openingLeft(int lane) => lane * laneWidth + openingInset;
}

/// Capability tags describe the inspected renderer, not a released APK.
/// Keep these stable when an unrelated feature changes.
String rendererCapability(CosmeticMode mode) => 'cosmetic.${mode.name}.v1';

class CosmeticRendererCapabilities {
  const CosmeticRendererCapabilities(this.manifestVersions, this.renderers);

  final Set<int> manifestVersions;
  final Set<String> renderers;

  bool supports(CosmeticManifest manifest) =>
      manifestVersions.contains(manifest.schemaVersion) &&
      renderers.contains(manifest.requiredCapability);
}

final androidCosmeticSourceCapabilities = CosmeticRendererCapabilities(const {
  1,
}, Set.unmodifiable(CosmeticMode.values.map(rendererCapability)));

class CosmeticDimensions {
  const CosmeticDimensions(this.width, this.height);

  final int width;
  final int height;
  Map<String, Object> toJson() => {'width': width, 'height': height};

  static CosmeticDimensions? parse(Object? json) {
    if (json case {'width': final int width, 'height': final int height}) {
      if (width > 0 && height > 0) return CosmeticDimensions(width, height);
    }
    return null;
  }
}

final _objectPath = RegExp(
  r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(png|jpg|webp)$',
);
final _customId = RegExp(r'^custom-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');
final _accent = RegExp(r'^#[0-9a-fA-F]{6}$');
final _sha256 = RegExp(r'^[0-9a-f]{64}$');

class CosmeticAssetReference {
  const CosmeticAssetReference(
    this.path, {
    this.source,
    this.processed,
    this.mimeType,
    this.byteSize,
    this.sha256,
  });

  /// Immutable object path relative to eco-shop-art.
  final String path;
  final CosmeticDimensions? source;
  final CosmeticDimensions? processed;
  final String? mimeType;
  final int? byteSize;
  final String? sha256;

  Map<String, Object> toJson() => {
    'path': path,
    'source': ?source?.toJson(),
    'processed': ?processed?.toJson(),
    'mime_type': ?mimeType,
    'byte_size': ?byteSize,
    'sha256': ?sha256,
  };

  static CosmeticAssetReference? parse(Object? json) {
    if (json is! Map || json['path'] is! String) return null;
    final path = json['path'] as String;
    if (!_objectPath.hasMatch(path)) return null;
    const mime = {
      'png': 'image/png',
      'jpg': 'image/jpeg',
      'webp': 'image/webp',
    };
    final mimeType = json['mime_type'];
    final size = json['byte_size'];
    final hash = json['sha256'];
    final source = CosmeticDimensions.parse(json['source']);
    final processed = CosmeticDimensions.parse(json['processed']);
    if ((json.containsKey('source') && source == null) ||
        (json.containsKey('processed') && processed == null) ||
        (mimeType != null && mimeType != mime[path.split('.').last]) ||
        (size != null && (size is! int || size < 1 || size > 3145728)) ||
        (hash != null && (hash is! String || !_sha256.hasMatch(hash)))) {
      return null;
    }
    return CosmeticAssetReference(
      path,
      source: source,
      processed: processed,
      mimeType: mimeType as String?,
      byteSize: size as int?,
      sha256: hash as String?,
    );
  }
}

enum CosmeticValidation { unverified, browserChecked }

class CosmeticManifest {
  const CosmeticManifest({
    required this.cosmeticId,
    required this.category,
    required this.assetRevision,
    required this.mode,
    required this.runtime,
    this.thumbnail,
    this.accent,
    this.fallbackId,
    this.validation = CosmeticValidation.unverified,
    this.reviewRevision,
  });

  int get schemaVersion => 1;
  String get requiredCapability => rendererCapability(mode);
  final String cosmeticId;
  final CosmeticCategory category;
  final int assetRevision;
  final CosmeticMode mode;
  final CosmeticAssetReference? thumbnail;
  final Map<CosmeticAssetSlot, CosmeticAssetReference> runtime;
  final String? accent;
  final String? fallbackId;
  final CosmeticValidation validation;

  /// Candidate reviewed in the editor. This is never a server approval.
  final int? reviewRevision;

  Map<String, Object> toJson() => {
    'schema_version': schemaVersion,
    'cosmetic_id': cosmeticId,
    'category': category.name,
    'asset_revision': assetRevision,
    'mode': mode.name,
    'required_capability': requiredCapability,
    'thumbnail': ?thumbnail?.toJson(),
    'runtime': {
      for (final entry in runtime.entries) entry.key.name: entry.value.toJson(),
    },
    'config': {'accent': ?accent, 'fallback_id': ?fallbackId},
    'validation': validation.name,
    'review_revision': ?reviewRevision,
  };

  static CosmeticManifest? fromCatalogRow(Map<dynamic, dynamic> row) {
    final category = CosmeticCategory.parse(row['category']);
    final id = row['id'];
    if (category == null || id is! String) return null;
    return parse(row['asset_manifest'], id: id, category: category);
  }

  /// A malformed or unknown payload never falls back to its legacy art URLs.
  static CosmeticManifest? parse(
    Object? json, {
    required String id,
    required CosmeticCategory category,
  }) {
    if (json is! Map ||
        json['schema_version'] is! int ||
        json['schema_version'] != 1 ||
        json['cosmetic_id'] != id ||
        !_customId.hasMatch(id) ||
        json['category'] != category.name)
      return null;
    final revision = json['asset_revision'];
    final review = json['review_revision'];
    final mode = CosmeticMode.values
        .where((mode) => mode.name == json['mode'])
        .firstOrNull;
    final validation = CosmeticValidation.values
        .where((value) => value.name == (json['validation'] ?? 'unverified'))
        .firstOrNull;
    final config = json['config'] ?? const {};
    final slots = json['runtime'];
    if (revision is! int ||
        revision < 1 ||
        revision > 999999999 ||
        (json.containsKey('review_revision') &&
            (review is! int || review != revision)) ||
        mode == null ||
        mode.category != category ||
        validation == null ||
        json['required_capability'] != rendererCapability(mode) ||
        slots is! Map ||
        config is! Map ||
        config.keys.any((key) => key != 'accent' && key != 'fallback_id'))
      return null;
    final accent = config['accent'];
    if (mode == CosmeticMode.mazeScenery
        ? accent is! String || !_accent.hasMatch(accent)
        : config.containsKey('accent'))
      return null;
    final fallback = config['fallback_id'];
    if (config.containsKey('fallback_id') &&
        (mode != CosmeticMode.binsSingle || fallback != 'bins-classic'))
      return null;
    final runtime = <CosmeticAssetSlot, CosmeticAssetReference>{};
    for (final entry in slots.entries) {
      final slot = CosmeticAssetSlot.values
          .where((slot) => slot.name == entry.key)
          .firstOrNull;
      final asset = CosmeticAssetReference.parse(entry.value);
      if (slot == null || asset == null || !_geometryCompatible(mode, asset))
        return null;
      runtime[slot] = asset;
    }
    final thumbnail = CosmeticAssetReference.parse(json['thumbnail']);
    if (!mode.acceptsSlots(runtime.keys.toSet()) ||
        (json.containsKey('thumbnail') && thumbnail == null))
      return null;
    return CosmeticManifest(
      cosmeticId: id,
      category: category,
      assetRevision: revision,
      mode: mode,
      runtime: Map.unmodifiable(runtime),
      thumbnail: thumbnail,
      accent: accent as String?,
      fallbackId: fallback as String?,
      validation: validation,
      reviewRevision: review as int?,
    );
  }
}

bool _geometryCompatible(CosmeticMode mode, CosmeticAssetReference asset) {
  if (mode.requiresAlpha &&
      !asset.path.endsWith('.png') &&
      !asset.path.endsWith('.webp'))
    return false;
  if (mode == CosmeticMode.mascotOverlay) {
    return asset.processed?.width == 980 && asset.processed?.height == 1220;
  }
  if (asset.processed case final size?) {
    return switch (mode) {
      CosmeticMode.portrait || CosmeticMode.frame => size.width == size.height,
      _ => true,
    };
  }
  return true;
}

/// Compatibility adapter for the existing overloaded art/equipment_art fields.
/// Versioned assets have their own object references and do not use this adapter.
class LegacyCosmeticAssets {
  const LegacyCosmeticAssets({
    this.thumbnail,
    this.runtimeImage,
    this.slots = const {},
    this.accent,
    this.mode,
  });

  final String? thumbnail;
  final String? runtimeImage;
  final Map<CosmeticAssetSlot, String> slots;
  final String? accent;
  final CosmeticMode? mode;

  static LegacyCosmeticAssets? read({
    required CosmeticCategory category,
    required bool bundled,
    required Object? art,
    required Object? equipment,
  }) {
    final image = art is String && art.isNotEmpty ? art : null;
    if (bundled) return LegacyCosmeticAssets(thumbnail: image);
    if (image == null || (equipment != null && equipment is! Map)) return null;
    final config = (equipment as Map?) ?? const {};
    final mode = switch (category) {
      CosmeticCategory.catcherBinSkin =>
        binSlots.where((slot) => config.containsKey(slot.name)).length == 1
            ? CosmeticMode.binsSingle
            : CosmeticMode.binsFull,
      CosmeticCategory.catcherBackground => CosmeticMode.catcherScenery,
      CosmeticCategory.mazeTheme => CosmeticMode.mazeScenery,
      CosmeticCategory.mascotOutfit => switch (config['mascot_mode']) {
        'overlay' => CosmeticMode.mascotOverlay,
        null || 'sprite' => CosmeticMode.mascotSprite,
        _ => null,
      },
      CosmeticCategory.playerAvatar => CosmeticMode.portrait,
      CosmeticCategory.avatarBorder => CosmeticMode.frame,
      CosmeticCategory.profileBanner => CosmeticMode.banner,
      CosmeticCategory.playerTitle => CosmeticMode.titleText,
    };
    if (mode == null) return null;
    final slots = <CosmeticAssetSlot, String>{
      for (final slot in binSlots)
        if (config[slot.name] case final String path when path.isNotEmpty)
          slot: path,
    };
    final allowed = switch (category) {
      CosmeticCategory.catcherBinSkin =>
        binSlots.map((slot) => slot.name).toSet(),
      CosmeticCategory.mazeTheme => {'accent'},
      CosmeticCategory.mascotOutfit => {'mascot_mode'},
      _ => <String>{},
    };
    if (config.keys.any((key) => key != 'reviewed' && !allowed.contains(key)) ||
        (category == CosmeticCategory.catcherBinSkin &&
            !mode.acceptsSlots(slots.keys.toSet())))
      return null;
    final accent = config['accent'];
    if (mode == CosmeticMode.mazeScenery &&
        (accent is! String || !_accent.hasMatch(accent)))
      return null;
    return LegacyCosmeticAssets(
      thumbnail: image,
      runtimeImage: mode.imageSlot != null ? image : null,
      slots: Map.unmodifiable(slots),
      accent: accent as String?,
      mode: mode,
    );
  }

  Map<String, Object> toEquipmentArt({bool reviewed = false}) => {
    if (reviewed) 'reviewed': true,
    for (final entry in slots.entries) entry.key.name: entry.value,
    'accent': ?accent,
    if (mode == CosmeticMode.mascotOverlay) 'mascot_mode': 'overlay',
    if (mode == CosmeticMode.mascotSprite) 'mascot_mode': 'sprite',
  };
}
