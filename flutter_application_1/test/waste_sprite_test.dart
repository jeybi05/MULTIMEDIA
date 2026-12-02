import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/economy/cosmetic_image_engine.dart';
import 'package:flutter_application_1/features/waste_items/waste_sprite.dart';
import 'package:flutter_application_1/features/waste_items/waste_illustration.dart';
import 'package:flutter_application_1/main.dart' show WasteSpriteWorkbench;
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _specimen({
  bool transparent = false,
  bool busy = false,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  if (!transparent) {
    canvas.drawColor(const ui.Color(0xfff3eee6), ui.BlendMode.src);
  }
  if (busy) {
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, 60, 100),
      ui.Paint()..color = const ui.Color(0xff3b5640),
    );
  }
  canvas.drawRect(
    const ui.Rect.fromLTWH(40, 24, 40, 52),
    ui.Paint()..color = const ui.Color(0xffac2515),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(120, 100);
  try {
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
        .asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('vertical tracing prepares the sprite and padding updates it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 650));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final source = (await tester.runAsync(() => _specimen(busy: true)))!;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WasteSpriteWorkbench(
            photo: source,
            info: inspectCosmeticSource(source),
          ),
        ),
      ),
    );
    final useSprite = find.widgetWithText(FilledButton, 'Use this sprite');
    final trace = find.text('Trace object');
    final preview = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.semanticLabel == 'Transparent specimen sprite',
    );
    bool ready() => tester.widget<FilledButton>(useSprite).onPressed != null;
    Future<void> waitUntil(bool Function() condition) async {
      for (var i = 0; i < 30 && !condition(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(condition(), isTrue);
    }

    await waitUntil(
      () => find.byType(LinearProgressIndicator).evaluate().isEmpty,
    );
    await tester.tap(trace);
    await tester.pump();
    final photo = tester.getRect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.semanticLabel == 'Original specimen photo',
      ),
    );
    Offset point(double x, double y) =>
        photo.topLeft + Offset(photo.width * x, photo.height * y);
    final gesture = await tester.startGesture(point(.34, .25));
    await gesture.moveTo(point(.34, .75));
    await gesture.moveTo(point(.65, .75));
    await gesture.moveTo(point(.65, .25));
    await gesture.up();
    await tester.pump();
    await waitUntil(ready);
    final firstImage = tester.widget<Image>(preview).image;
    final slider = find.byType(Slider);
    await tester.ensureVisible(slider);
    await tester.pump();
    final adjustment = tester.getRect(slider);
    await tester.tapAt(Offset(adjustment.right - 25, adjustment.center.dy));
    await tester.pump();
    expect(ready(), isFalse);
    expect(preview, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 260));
    await waitUntil(ready);
    expect(tester.widget<Image>(preview).image, isNot(firstImage));
  });
  test(
    'illustration smooths texture without bleeding across pigment or alpha',
    () {
      const width = 24;
      const height = 12;
      final pixels = Uint8List(width * height * 4);
      int at(int x, int y) => (y * width + x) * 4;
      for (var y = 2; y < height - 2; y++) {
        for (var x = 2; x < width - 2; x++) {
          final texture = (x + y).isEven ? -12 : 12;
          final paint = x < 9 ? [185, 42, 35] : [75, 111, 156];
          pixels.setRange(at(x, y), at(x, y) + 4, [
            ...paint.map((channel) => channel + texture),
            255,
          ]);
        }
      }
      final alpha = List.generate(width * height, (i) => pixels[4 * i + 3]);
      illustrateWaste(pixels, width, height, straightAlpha: true);
      expect(List.generate(width * height, (i) => pixels[4 * i + 3]), alpha);
      expect((pixels[at(13, 5)] - pixels[at(14, 5)]).abs(), lessThan(24));
      expect(pixels[at(8, 5)] - pixels[at(8, 5) + 2], greaterThan(95));
      expect(pixels[at(9, 5) + 2] - pixels[at(9, 5)], greaterThan(50));
    },
  );
  for (final transparent in [false, true]) {
    test(
      'centers a specimen on transparent output (source alpha: $transparent)',
      () async {
        final output = await prepareWasteSprite(
          await _specimen(transparent: transparent),
        );
        final codec = await ui.instantiateImageCodec(output);
        final result = (await codec.getNextFrame()).image;
        try {
          expect((result.width, result.height), (384, 384));
          final pixels = (await result.toByteData())!;
          int alpha(int x, int y) => pixels.getUint8((y * 384 + x) * 4 + 3);
          expect(alpha(0, 0), 0);
          expect(alpha(192, 192), 255);
          expect(alpha(70, 32), 255);
          expect(alpha(45, 192), 0);
        } finally {
          result.dispose();
          codec.dispose();
        }
      },
    );
  }
  test('rejects a photo with a multi-color perimeter', () async {
    final photo = await _specimen(busy: true);
    await expectLater(prepareWasteSprite(photo), throwsFormatException);
  });
  test(
    'a traced cutout keeps the selected object on a complex background',
    () async {
      final source = await _specimen(busy: true);
      final png = await prepareWasteSprite(
        source,
        outline: const [
          ui.Offset(1 / 3, .24),
          ui.Offset(2 / 3, .24),
          ui.Offset(2 / 3, .76),
          ui.Offset(1 / 3, .76),
        ],
        padding: 40,
      );
      final codec = await ui.instantiateImageCodec(png);
      final image = (await codec.getNextFrame()).image;
      try {
        final data = (await image.toByteData())!;
        expect(data.getUint8((192 * 384 + 192) * 4), 0xac);
        expect(data.getUint8((30 * 384 + 192) * 4 + 3), 0);
      } finally {
        image.dispose();
        codec.dispose();
      }
    },
  );
  test('rejects malformed image bytes', () async {
    await expectLater(prepareWasteSprite(Uint8List(24)), throwsFormatException);
  });
  test(
    'illustrated shading changes tone and thumbnail preserves transparency',
    () async {
      final source = await _specimen(transparent: true);
      final styled = await prepareWasteSprite(source, stylized: true);
      final thumbnail = await wasteSpriteThumbnail(styled);
      final codec = await ui.instantiateImageCodec(thumbnail);
      final image = (await codec.getNextFrame()).image;
      try {
        expect((image.width, image.height), (96, 96));
        final data = (await image.toByteData())!;
        expect(data.getUint8(3), 0);
        final center = (48 * 96 + 48) * 4;
        expect(data.getUint8(center + 3), 255);
        expect(data.getUint8(center), isNot(0xac));
        expect(data.getUint8(center), greaterThan(data.getUint8(center + 1)));
      } finally {
        image.dispose();
        codec.dispose();
      }
    },
  );
}
