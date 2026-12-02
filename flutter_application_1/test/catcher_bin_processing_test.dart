import 'dart:typed_data';
import 'dart:ui';

import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';
import 'package:flutter_application_1/features/economy/catcher_bin_processing.dart';
import 'package:flutter_application_1/features/economy/cosmetic_draft_saver.dart';
import 'package:flutter_application_1/features/economy/cosmetic_image_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _sprite(
  int side,
  Rect art,
  Color color, {
  bool opaque = false,
}) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  if (opaque) canvas.drawColor(const Color(0xffffffff), BlendMode.src);
  canvas.drawRect(art, Paint()..color = color);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  try {
    final bytes = (await image.toByteData(format: ImageByteFormat.png))!;
    return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

Future<int> _pixel(Uint8List bytes, int x, int y) async {
  final codec = await instantiateImageCodec(bytes);
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final data = (await image.toByteData(format: ImageByteFormat.rawRgba))!;
      return data.getUint32((y * image.width + x) * 4);
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const red = Color(0xffff0000);

  test('a replacement failure preserves the saved manifest and retry clears its review', () async {
    const id = 'custom-aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
    const oldPath =
        'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb/cccccccc-cccc-cccc-cccc-000000000000.png';
    const newPath =
        'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb/cccccccc-cccc-cccc-cccc-000000000001.png';
    const previous = CosmeticManifest(
      cosmeticId: id,
      category: CosmeticCategory.catcherBinSkin,
      assetRevision: 2,
      mode: CosmeticMode.binsSingle,
      runtime: {CosmeticAssetSlot.green: CosmeticAssetReference(oldPath)},
      fallbackId: 'bins-classic',
      reviewRevision: 2,
    );
    final replacement = await processCosmeticImage(
      await _sprite(320, const Rect.fromLTWH(52, 10, 184, 280), red),
      CosmeticMode.binsSingle,
    );
    var stored = previous;
    var attempts = 0;
    var allocated = 0;
    final saver = CosmeticDraftSaver(
      newPath: (_) {
        allocated++;
        return newPath;
      },
      upload: (_, _) async {
        if (++attempts == 1) throw StateError('Upload failed');
      },
      commit: (manifest) async {
        stored = manifest;
        return 3;
      },
    );
    Future<int> save() => saver.save(
      cosmeticId: id,
      mode: CosmeticMode.binsSingle,
      files: {CosmeticAssetSlot.green: replacement},
      previous: previous,
    );
    await expectLater(save(), throwsStateError);
    expect(stored, same(previous));
    expect(await save(), 3);
    expect(stored.assetRevision, 3);
    expect(stored.reviewRevision, isNull);
    expect(stored.runtime.values.single.path, newPath);
    expect(allocated, 1);
  });

  test('normalizes tightly cropped and heavily padded art with the same proportions', () async {
    final tight = await _sprite(
      240,
      const Rect.fromLTWH(10, 12, 120, 210),
      red,
    );
    final padded = await _sprite(
      1000,
      const Rect.fromLTWH(700, 500, 120, 210),
      red,
    );
    final a = await processCosmeticImage(tight, CosmeticMode.binsSingle);
    final b = await processCosmeticImage(padded, CosmeticMode.binsSingle);
    expect(a.visibleBounds, const Rect.fromLTWH(10, 12, 120, 210));
    expect(b.visibleBounds, const Rect.fromLTWH(700, 500, 120, 210));
    expect(a.placementBounds, b.placementBounds);
    expect(
      a.placementBounds!.width / a.placementBounds!.height,
      closeTo(120 / 210, 1e-10),
    );
    expect(a.placementBounds!.center.dx, 160);
    expect(a.placementBounds!.bottom, greaterThan(298));
    expect([a.size.width, a.size.height, a.mimeType], [320, 320, 'image/png']);
  });

  test('apply position, zoom and padding changes the asset and Auto Fit restores placement', () async {
    final source = await _sprite(
      400,
      const Rect.fromLTWH(50, 55, 150, 240),
      red,
    );
    final fitted = await processCosmeticImage(source, CosmeticMode.binsFull);
    final moved = await processCosmeticImage(
      source,
      CosmeticMode.binsFull,
      binAdjustment: const CatcherBinAdjustment(
        zoom: .84,
        horizontal: .8,
        vertical: -.8,
        padding: .1,
      ),
    );
    expect(moved.hash, isNot(fitted.hash));
    expect(moved.placementBounds!.center.dx, greaterThan(160));
    expect(
      moved.placementBounds!.bottom,
      lessThan(fitted.placementBounds!.bottom),
    );
    expect(moved.placementBounds!.left, greaterThanOrEqualTo(32));
    final reset = await processCosmeticImage(
      source,
      CosmeticMode.binsFull,
      binAdjustment: const CatcherBinAdjustment(),
    );
    expect(reset.hash, fitted.hash);
    expect(reset.placementBounds, fitted.placementBounds);
    await expectLater(
      processCosmeticImage(
        source,
        CosmeticMode.binsFull,
        binAdjustment: const CatcherBinAdjustment(zoom: 1.3),
      ),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'message',
          contains('clip'),
        ),
      ),
    );
  });

  test('rejects opaque, invisible and too small bin art', () async {
    for (final input in [
      await _sprite(
        320,
        const Rect.fromLTWH(64, 30, 110, 260),
        red,
        opaque: true,
      ),
      await _sprite(320, Rect.zero, red),
      await _sprite(320, const Rect.fromLTWH(50, 60, 20, 20), red),
    ]) {
      await expectLater(
        processCosmeticImage(input, CosmeticMode.binsSingle),
        throwsFormatException,
      );
    }
  });

  test('four independent slots compose an ordered cover; each single override keeps Classic', () async {
    const id = 'custom-aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
    const colors = [
      Color(0xffff0000),
      Color(0xff00ff00),
      Color(0xff0000ff),
      Color(0xffffff00),
    ];
    final files = <CosmeticAssetSlot, ProcessedCosmeticImage>{};
    for (final (index, slot) in binSlots.indexed) {
      files[slot] = await processCosmeticImage(
        await _sprite(
          400,
          Rect.fromLTWH(40, 18, 170.0 + index * 10, 275),
          colors[index],
        ),
        CosmeticMode.binsFull,
      );
    }
    final cover = await composeCosmeticThumbnail(
      [for (final slot in binSlots) files[slot]!.bytes],
      grid: true,
      binCollection: true,
    );
    expect([cover.size.width, cover.size.height], [384, 384]);
    expect(await _pixel(cover.bytes, 96, 96), 0xff0000ff);
    expect(await _pixel(cover.bytes, 288, 96), 0x00ff00ff);
    expect(await _pixel(cover.bytes, 96, 288), 0x0000ffff);
    expect(await _pixel(cover.bytes, 288, 288), 0xffff00ff);
    expect(await _pixel(cover.bytes, 192, 192), 0);

    var next = 0;
    var uploads = 0;
    late CosmeticManifest stored;
    final saver = CosmeticDraftSaver(
      newPath: (ext) =>
          'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb/cccccccc-cccc-cccc-cccc-${(++next).toString().padLeft(12, '0')}.$ext',
      upload: (_, _) async {
        uploads++;
      },
      commit: (manifest) async {
        stored = manifest;
        return 1;
      },
    );
    await saver.save(
      cosmeticId: id,
      mode: CosmeticMode.binsFull,
      files: files,
      cover: cover,
    );
    expect(stored.runtime.keys, binSlots);
    expect(
      stored.runtime.values.map((asset) => asset.path),
      everyElement(isNot(stored.thumbnail?.path)),
    );
    expect(uploads, 5);
    await expectLater(
      saver.save(
        cosmeticId: id,
        mode: CosmeticMode.binsFull,
        files: {for (final slot in binSlots.take(3)) slot: files[slot]!},
      ),
      throwsFormatException,
    );
    expect(uploads, 5);
    for (final slot in binSlots) {
      final previous = stored;
      await saver.save(
        cosmeticId: id,
        mode: CosmeticMode.binsSingle,
        files: {slot: files[slot]!},
        previous: previous,
      );
      expect(stored.runtime.keys, [slot]);
      expect(stored.fallbackId, 'bins-classic');
      expect(stored.assetRevision, previous.assetRevision + 1);
      expect(stored.reviewRevision, isNull);
    }
  });
}
