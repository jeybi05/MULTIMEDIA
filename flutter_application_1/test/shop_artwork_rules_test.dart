import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_application_1/features/economy/shop_artwork_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _art(int width, int height, Rect paintArea) async {
  final recorder = PictureRecorder();
  Canvas(recorder)
      .drawRect(paintArea, Paint()..color = const Color(0xFF159552));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    final png = (await image.toByteData(format: ImageByteFormat.png))!;
    return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('square and portrait sources are accepted as scenery without changing avatar rules', () async {
    final square = await _art(512, 512, const Rect.fromLTWH(0, 0, 512, 512));
    expect(
      await validateShopArtwork(square, png: true, type: 'playerAvatar'),
      isNull,
    );
    expect(
      await validateShopArtwork(square, png: true, type: 'catcherBackground'),
      isNull,
    );
    final portrait = await _art(420, 640, const Rect.fromLTWH(0, 0, 420, 640));
    expect(
      await validateShopArtwork(portrait, png: true, type: 'catcherBackground'),
      isNull,
    );
    expect(
      await validateShopArtwork(portrait, png: true, type: 'profileBanner'),
      isNull,
    );
    expect(
      await validateShopArtwork(portrait, png: true, type: 'playerAvatar'),
      contains('square'),
    );
  });

  test('an outfit layer preserves the mascot face and exact canvas', () async {
    final jacket = await _art(
      980,
      1220,
      const Rect.fromLTWH(270, 540, 510, 390),
    );
    final overFace = await _art(
      980,
      1220,
      const Rect.fromLTWH(420, 215, 370, 210),
    );
    final opaque = await _art(980, 1220, const Rect.fromLTWH(0, 0, 980, 1220));
    Future<String?> check(Uint8List data) => validateShopArtwork(
      data,
      png: true,
      type: 'mascotOutfit',
      mascotOverlay: true,
    );
    expect(await check(jacket), isNull);
    expect(await check(overFace), contains('eyes and mouth'));
    expect(await check(opaque), contains('transparent'));
  });

  test('opaque or non-PNG bin sprites are rejected', () async {
    final sprite = await _art(320, 320, const Rect.fromLTWH(55, 40, 210, 250));
    final opaque = await _art(320, 320, const Rect.fromLTWH(0, 0, 320, 320));
    Future<String?> check(Uint8List bytes, bool png) => validateShopArtwork(
      bytes,
      png: png,
      type: 'catcherBinSkin',
      binSprite: true,
    );
    expect(await check(sprite, true), isNull);
    expect(await check(sprite, false), contains('PNG'));
    expect(await check(opaque, true), contains('transparent'));
  });
}
