import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/services/slot_detector.dart';

void _fillRect(
  img.Image image, {
  required int x1,
  required int y1,
  required int x2,
  required int y2,
  required img.Color color,
}) {
  for (var y = y1; y < y2; y++) {
    for (var x = x1; x < x2; x++) {
      image.setPixelRgba(x, y, color.r, color.g, color.b, color.a);
    }
  }
}

img.Image _transparentHolesFrame() {
  final image = img.Image(width: 240, height: 480, numChannels: 4);
  img.fill(image, color: img.ColorRgba8(22, 22, 24, 255));
  final transparent = img.ColorRgba8(0, 0, 0, 0);
  _fillRect(image, x1: 24, y1: 24, x2: 216, y2: 120, color: transparent);
  _fillRect(image, x1: 24, y1: 140, x2: 216, y2: 236, color: transparent);
  _fillRect(image, x1: 24, y1: 256, x2: 216, y2: 352, color: transparent);
  _fillRect(image, x1: 24, y1: 372, x2: 216, y2: 468, color: transparent);
  return image;
}

img.Image _solidPlaceholderFrame() {
  final image = img.Image(width: 300, height: 450, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(242, 240, 236));
  final dark = img.ColorRgb8(18, 18, 20);
  _fillRect(image, x1: 48, y1: 54, x2: 148, y2: 204, color: dark);
  _fillRect(image, x1: 152, y1: 246, x2: 252, y2: 396, color: dark);
  return image;
}

img.Image _plainFrame() {
  final image = img.Image(width: 300, height: 450, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(232, 232, 232));
  return image;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mendeteksi empat lubang transparan sebagai slot overlay', () async {
    final result = await SlotDetector.analyzeDesign(
      img.encodePng(_transparentHolesFrame()),
    );

    expect(result.slots.length, 4);
    expect(result.method, SlotDetectionMethod.alphaHoles);
    expect(result.layerMode, DesignLayerMode.overlay);
    expect(result.hasTransparency, isTrue);
    expect(result.isFallback, isFalse);

    final sorted = List<SlotRect>.from(result.slots);
    expect(sorted[0].w, greaterThan(0.6));
    expect(sorted[0].h, greaterThan(0.15));
    expect(sorted[0].y, lessThan(sorted[1].y));
    expect(sorted[1].y, lessThan(sorted[2].y));
    expect(sorted[2].y, lessThan(sorted[3].y));
  });

  test('mendeteksi dua kotak opaque gelap sebagai slot background', () async {
    final result = await SlotDetector.analyzeDesign(
      img.encodePng(_solidPlaceholderFrame()),
    );

    expect(result.slots.length, 2);
    expect(result.method, SlotDetectionMethod.uniformColor);
    expect(result.layerMode, DesignLayerMode.background);
    expect(result.hasTransparency, isFalse);
    expect(result.isFallback, isFalse);

    final sorted = List<SlotRect>.from(result.slots);
    expect(sorted[0].y, lessThan(sorted[1].y));
    expect(sorted[0].w, greaterThan(0.25));
    expect(sorted[0].h, greaterThan(0.25));
  });

  test('memakai fallback grid saat gambar tidak punya area kontras', () async {
    final result = await SlotDetector.analyzeDesign(
      img.encodePng(_plainFrame()),
    );

    expect(result.slots.length, 3);
    expect(result.method, SlotDetectionMethod.gridFallback);
    expect(result.layerMode, DesignLayerMode.background);
    expect(result.isFallback, isTrue);
    expect(result.summary, contains('diperkirakan'));
  });

  test('menolak byte kosong dengan pesan yang ramah', () async {
    expect(
      () => SlotDetector.detectSlots(Uint8List(0)),
      throwsA(
        isA<SlotDetectionException>().having(
          (error) => error.message,
          'message',
          contains('kosong'),
        ),
      ),
    );
  });
}
