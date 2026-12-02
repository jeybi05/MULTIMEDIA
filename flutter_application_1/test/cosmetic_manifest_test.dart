import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = 'custom-aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
const _picture =
    'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb/cccccccc-cccc-cccc-cccc-cccccccccccc.png';
const _cover =
    'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb/dddddddd-dddd-dddd-dddd-dddddddddddd.jpg';

CosmeticManifest _candidate(CosmeticMode mode) => CosmeticManifest(
  cosmeticId: _id,
  category: mode.category,
  assetRevision: 2,
  mode: mode,
  runtime: {
    ?mode.imageSlot: mode == CosmeticMode.mascotOverlay
        ? const CosmeticAssetReference(
            _picture,
            processed: CosmeticDimensions(980, 1220),
          )
        : const CosmeticAssetReference(_picture),
    if (mode == CosmeticMode.binsFull)
      for (final slot in binSlots) slot: const CosmeticAssetReference(_picture),
    if (mode == CosmeticMode.binsSingle)
      CosmeticAssetSlot.blue: const CosmeticAssetReference(_picture),
  },
  accent: mode == CosmeticMode.mazeScenery ? '#123ABC' : null,
  fallbackId: mode == CosmeticMode.binsSingle ? 'bins-classic' : null,
);

CosmeticManifest? _parse(CosmeticMode mode, Map<String, Object?> json) =>
    CosmeticManifest.parse(json, id: _id, category: mode.category);

void main() {
  test('all eight categories round-trip with optional metadata omitted', () {
    expect(CosmeticMode.values.map((mode) => mode.category).toSet().length, 8);
    for (final mode in CosmeticMode.values) {
      final input = _candidate(mode).toJson();
      final parsed = _parse(mode, input);
      expect(parsed?.toJson(), input, reason: mode.name);
      expect(androidCosmeticSourceCapabilities.supports(parsed!), isTrue);
      expect(
        const CosmeticRendererCapabilities({}, {}).supports(parsed),
        isFalse,
      );
    }
  });

  test(
    'unknown schema, category, mode, capability and bad review fail closed',
    () {
      const mode = CosmeticMode.portrait;
      final json = _candidate(mode).toJson();
      for (final override in [
        {'schema_version': 72},
        {'category': 'mascotAccessory'},
        {'mode': 'animatedAvatar'},
        {'required_capability': 'cosmetic.portrait.v2'},
        {'review_revision': 1},
        {'review_revision': 2.0},
        {'validation': 'trusted'},
        {
          'runtime': {
            'banner': {'path': _picture},
          },
        },
        {
          'config': {
            'focal_point': [0.5, 0.5],
          },
        },
      ]) {
        expect(
          _parse(mode, {...json, ...override}),
          isNull,
          reason: '$override',
        );
      }
    },
  );

  test(
    'reference metadata stays separate from runtime slots and draft review',
    () {
      const mode = CosmeticMode.portrait;
      final hash = List.filled(64, 'a').join();
      final json = {
        ..._candidate(mode).toJson(),
        'thumbnail': const CosmeticAssetReference(_cover).toJson(),
        'runtime': {
          'portrait': CosmeticAssetReference(
            _picture,
            source: const CosmeticDimensions(960, 1440),
            processed: const CosmeticDimensions(512, 512),
            mimeType: 'image/png',
            byteSize: 30112,
            sha256: hash,
          ).toJson(),
        },
        'validation': 'browserChecked',
        'review_revision': 2,
      };
      final parsed = _parse(mode, json)!;
      expect(parsed.toJson(), json);
      expect(parsed.thumbnail?.path, _cover);
      expect(parsed.runtime[CosmeticAssetSlot.portrait]?.path, _picture);
      expect(
        CosmeticAssetReference.parse({
          'path': 'https://example.test/image.png',
        }),
        isNull,
      );
      expect(
        CosmeticAssetReference.parse({
          'path': _picture,
          'mime_type': 'image/jpeg',
        }),
        isNull,
      );
      expect(
        CosmeticAssetReference.parse({'path': _picture, 'sha256': 'invalid'}),
        isNull,
      );
    },
  );

  test('bin modes require one or four slots and only the Classic fallback', () {
    const mode = CosmeticMode.binsSingle;
    final single = _candidate(mode).toJson();
    expect(_parse(mode, single)?.fallbackId, 'bins-classic');
    expect(
      _parse(mode, {
        ...single,
        'config': {'fallback_id': 'bins-gold'},
      }),
      isNull,
    );
    expect(
      _parse(mode, {
        ...single,
        'runtime': {
          'blue': {'path': _picture},
          'red': {'path': _picture},
        },
      }),
      isNull,
    );
    expect(
      _parse(
        CosmeticMode.binsFull,
        _candidate(CosmeticMode.binsFull).toJson(),
      )?.runtime.length,
      4,
    );
  });

  test('mascot overlays and sprites require separate slots and compatible geometry', () {
    const mode = CosmeticMode.mascotOverlay;
    final overlay = _candidate(mode).toJson();
    expect(
      _parse(mode, {
        ...overlay,
        'runtime': {
          'sprite': {'path': _picture},
        },
      }),
      isNull,
    );
    expect(
      _parse(mode, {
        ...overlay,
        'runtime': {
          'overlay': {
            'path': _picture,
            'processed': {'width': 512, 'height': 512},
          },
        },
      }),
      isNull,
    );
    expect(
      _parse(mode, {
        ...overlay,
        'runtime': {
          'overlay': {
            'path': _picture,
            'processed': {'width': 980, 'height': 1220},
          },
        },
      }),
      isNotNull,
    );
    expect(
      _parse(
        CosmeticMode.mascotSprite,
        _candidate(CosmeticMode.mascotSprite).toJson(),
      ),
      isNotNull,
    );
  });

  test('legacy adapters preserve old payloads and never treat bundled covers as runtime art', () {
    LegacyCosmeticAssets? read(
      CosmeticCategory category,
      Object? equipment, {
      bool bundled = false,
    }) => LegacyCosmeticAssets.read(
      category: category,
      bundled: bundled,
      art: _cover,
      equipment: equipment,
    );
    expect(
      read(
        CosmeticCategory.catcherBackground,
        null,
        bundled: true,
      )?.runtimeImage,
      isNull,
    );
    expect(
      read(CosmeticCategory.catcherBackground, null, bundled: true)?.thumbnail,
      _cover,
    );
    expect(
      read(CosmeticCategory.catcherBackground, null)?.runtimeImage,
      _cover,
    );
    expect(read(CosmeticCategory.playerTitle, null)?.runtimeImage, isNull);
    expect(
      read(CosmeticCategory.mascotOutfit, null)?.mode,
      CosmeticMode.mascotSprite,
    );
    expect(
      read(CosmeticCategory.mascotOutfit, {'mascot_mode': 'future'}),
      isNull,
    );
    expect(read(CosmeticCategory.mazeTheme, {'accent': 'orange'}), isNull);
    expect(
      read(CosmeticCategory.catcherBinSkin, {
        'blue': _picture,
      })?.toEquipmentArt(reviewed: true),
      {'blue': _picture, 'reviewed': true},
    );
  });
}
