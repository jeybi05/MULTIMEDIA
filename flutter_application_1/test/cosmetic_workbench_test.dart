import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';
import 'package:flutter_application_1/features/economy/cosmetic_draft_saver.dart';
import 'package:flutter_application_1/features/economy/cosmetic_image_engine.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_test/flutter_test.dart';

const _id = 'custom-aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';

Future<Uint8List> _image(int width, int height, {bool alpha = false}) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  if (!alpha) {
    canvas.drawColor(const Color(0xff004ddd), BlendMode.src);
  }
  canvas.drawRect(
    Rect.fromLTWH(width * .30, height * .42, width * .4, height * .44),
    Paint()..color = const Color(0xff19a559),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    final data = (await image.toByteData(format: ImageByteFormat.png))!;
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('educational artwork fits a landscape scene and a square thumbnail', () async {
    final photo = await _image(480, 300);
    final scene = await processCosmeticImage(
      photo, CosmeticMode.banner, educationalScene: true, cropRatio: 2,
    );
    final thumbnail = await processCosmeticImage(
      photo, CosmeticMode.banner, educationalScene: true,
      thumbnail: true, cropRatio: 1,
    );
    expect(scene.size.width, scene.size.height * 2);
    expect(thumbnail.size.width, thumbnail.size.height);
    expect(scene.transparency, isFalse);
    expect(scene.bytes.length, lessThanOrEqualTo(cosmeticOutputLimit));
    for (final (file, mime) in [
      ('category-biodegradable.jpg', 'image/jpeg'),
      ('banana.webp', 'image/webp'),
    ]) {
      final bytes = await File('assets/expedition/games/waste/$file').readAsBytes();
      final artwork = await processCosmeticImage(
        bytes, CosmeticMode.banner, educationalScene: true, cropRatio: 2,
      );
      expect(artwork.source.mimeType, mime);
      expect(artwork.bytes, isNotEmpty);
    }
    expect(
      processCosmeticImage(Uint8List(12), CosmeticMode.banner, educationalScene: true),
      throwsFormatException,
    );
  });

  test('publication output preserves source coverage and bakes optional focal zoom', () async {
    final source = await _image(640, 880);
    final background = await processCosmeticImage(
      source,
      CosmeticMode.catcherScenery,
      trustedPng: true,
    );
    expect(background.mimeType, 'image/png');
    expect(
      background.size.width / background.size.height,
      closeTo(640 / 880, .004),
    );
    final placement = await processCosmeticImage(
      source,
      CosmeticMode.catcherScenery,
      trustedPng: true,
      cropRatio: .6,
      focus: const Offset(.6, .2),
      zoom: 1.15,
    );
    expect(placement.size.width / placement.size.height, closeTo(.6, .004));
    expect(placement.hash, isNot(background.hash));
    final thumbnail = await composeCosmeticThumbnail([
      placement.bytes,
    ], trustedPng: true);
    expect(thumbnail.mimeType, 'image/png');
    expect(thumbnail.hash, isNot(placement.hash));
  });

  test(
    'a mascot sprite trims and keeps the original figure proportions',
    () async {
      final source = await _image(520, 740, alpha: true);
      final sprite = await processCosmeticImage(
        source,
        CosmeticMode.mascotSprite,
        trustedPng: true,
      );
      expect([sprite.size.width, sprite.size.height], [980, 1220]);
      expect(sprite.transparency, isTrue);
      final adjusted = await processCosmeticImage(
        source,
        CosmeticMode.mascotSprite,
        trustedPng: true,
        zoom: .8,
        focus: const Offset(.4, .7),
      );
      expect(adjusted.hash, isNot(sprite.hash));
    },
  );

  test(
    'detects PNG, JPEG and WebP and rejects corrupt and oversized sources',
    () async {
      final png = await _image(420, 640);
      final jpg = File('assets/expedition/players/avatars/avatar-diver.jpg')
          .readAsBytesSync();
      final webp = File('assets/expedition/games/waste/paper-bag.webp')
          .readAsBytesSync();
      expect(
        (await processCosmeticImage(
          png,
          CosmeticMode.portrait,
        )).source.mimeType,
        'image/png',
      );
      expect(
        (await processCosmeticImage(
          jpg,
          CosmeticMode.portrait,
        )).source.mimeType,
        'image/jpeg',
      );
      expect(
        (await processCosmeticImage(
          webp,
          CosmeticMode.titleText,
          thumbnail: true,
        )).source.mimeType,
        'image/webp',
      );
      expect(() => inspectCosmeticSource(Uint8List(32)), throwsFormatException);
      expect(
        () => inspectCosmeticSource(Uint8List(cosmeticSourceLimit + 1)),
        throwsFormatException,
      );
      final bomb = Uint8List.fromList(png);
      ByteData.sublistView(bomb)
        ..setUint32(16, 4096)
        ..setUint32(20, 4096);
      expect(() => inspectCosmeticSource(bomb), throwsFormatException);
      final truncated = Uint8List.sublistView(png, 0, 24);
      await expectLater(
        processCosmeticImage(truncated, CosmeticMode.portrait),
        throwsFormatException,
      );
    },
  );

  test('avatars crop on a focal point and banner cropping is opt-in', () async {
    final source = await _image(700, 900);
    final avatar = await processCosmeticImage(
      source,
      CosmeticMode.portrait,
      focus: const Offset(.5, 1),
    );
    expect([avatar.size.width, avatar.size.height], [512, 512]);
    expect(cosmeticCrop(700, 900, 1, const Offset(.5, 1)).top, 200);
    final banner = await processCosmeticImage(source, CosmeticMode.banner);
    expect([banner.size.width, banner.size.height], [700, 900]);
    final cropped = await processCosmeticImage(
      source,
      CosmeticMode.banner,
      cropRatio: 2,
    );
    expect([cropped.size.width, cropped.size.height], [700, 350]);
    expect(cropped.hash.length, 64);
    expect(cropped.hash, isNot(banner.hash));
  });

  test(
    'encodes opaque processed artwork and reads the resulting format',
    () async {
      final result = await processCosmeticImage(
        await _image(700, 900),
        CosmeticMode.banner,
      );
      expect(inspectCosmeticSource(result.bytes).mimeType, result.mimeType);
      expect(result.mimeType, kIsWeb ? 'image/webp' : 'image/png');
      expect(result.bytes.length, lessThanOrEqualTo(cosmeticOutputLimit));
    },
  );

  test(
    'pads and preserves alpha for bin sprites and protects the mascot canvas',
    () async {
      final bin = await processCosmeticImage(
        await _image(320, 400, alpha: true),
        CosmeticMode.binsSingle,
      );
      expect([bin.size.width, bin.size.height], [320, 320]);
      expect(bin.transparency, isTrue);
      await expectLater(
        processCosmeticImage(
          await _image(600, 800, alpha: true),
          CosmeticMode.mascotOverlay,
        ),
        throwsFormatException,
      );
      final outfit = await processCosmeticImage(
        await _image(980, 1220, alpha: true),
        CosmeticMode.mascotOverlay,
      );
      expect([outfit.size.width, outfit.size.height], [980, 1220]);
      expect(outfit.transparency, isTrue);
      final cover = await composeCosmeticThumbnail([bin.bytes], grid: true);
      expect([cover.size.width, cover.size.height], [384, 384]);
      expect(cover.hash, isNot(bin.hash));
    },
  );

  test('partial upload and commit retries retain IDs, files, and the previous draft', () async {
    final bin = await processCosmeticImage(
      await _image(320, 400, alpha: true),
      CosmeticMode.binsSingle,
    );
    final thumb = await composeCosmeticThumbnail([bin.bytes]);
    var paths = 0;
    var uploads = 0;
    var commits = 0;
    CosmeticManifest? saved;
    final transport = CosmeticDraftSaver(
      newPath: (ext) =>
          'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb/cccccccc-cccc-cccc-cccc-${(++paths).toString().padLeft(12, '0')}.$ext',
      upload: (_, _) async {
        uploads++;
        if (uploads == 2) throw StateError('Second upload failed');
      },
      commit: (manifest) async {
        commits++;
        if (commits == 1) throw StateError('Lost commit response');
        saved = manifest;
        return 1;
      },
    );
    Future<int> save() => transport.save(
      cosmeticId: _id,
      mode: CosmeticMode.binsSingle,
      files: {CosmeticAssetSlot.blue: bin},
      cover: thumb,
    );
    await expectLater(save(), throwsStateError);
    expect(saved, isNull);
    await expectLater(save(), throwsStateError);
    expect(await save(), 1);
    expect([paths, uploads, commits], [2, 3, 2]);
    expect(saved!.runtime.keys, [CosmeticAssetSlot.blue]);
    expect(saved!.thumbnail?.path, isNot(saved!.runtime.values.single.path));
    final before = saved!;
    final reviewed = CosmeticManifest.parse(
      {...before.toJson(), 'review_revision': 1},
      id: _id,
      category: before.category,
    )!;
    await transport.save(
      cosmeticId: _id,
      mode: CosmeticMode.binsSingle,
      files: const {},
      savedSlots: before.runtime,
      previous: reviewed,
    );
    expect(saved!.assetRevision, 2);
    expect(saved!.reviewRevision, isNull);
    await expectLater(
      transport.save(
        cosmeticId: _id,
        mode: CosmeticMode.binsFull,
        files: const {},
        savedSlots: before.runtime,
        previous: reviewed,
      ),
      throwsFormatException,
    );
    expect(uploads, 3);
  });
}
