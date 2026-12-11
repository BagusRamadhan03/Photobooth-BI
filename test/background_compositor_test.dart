import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:bussines_intelligence/services/background_compositor.dart';
import 'package:bussines_intelligence/services/background_segmentation_base.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('komposit menempelkan subjek ke background sesuai masker', () async {
    const size = 24;
    final subject = img.Image(width: size, height: size);
    img.fill(subject, color: img.ColorRgb8(220, 35, 35));
    final background = img.Image(width: size, height: size);
    img.fill(background, color: img.ColorRgb8(30, 80, 220));

    final alpha = Uint8List(size * size);
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        alpha[y * size + x] = x < size ~/ 2 ? 255 : 0;
      }
    }

    final result = await BackgroundCompositor.compose(
      subjectBytes: img.encodeJpg(subject, quality: 100),
      backgroundBytes: img.encodeJpg(background, quality: 100),
      mask: SegmentationAlphaMask(width: size, height: size, alpha: alpha),
    );

    expect(result, isNotNull);
    final output = img.decodeImage(result!)!;
    expect(output.width, size);
    expect(output.height, size);

    final left = output.getPixel(4, 12);
    final right = output.getPixel(19, 12);
    expect(left.r, greaterThan(140));
    expect(left.b, lessThan(120));
    expect(right.b, greaterThan(140));
    expect(right.r, lessThan(120));
  });

  test('normalisasi membatasi dimensi foto besar', () async {
    final image = img.Image(width: 2400, height: 1200);
    img.fill(image, color: img.ColorRgb8(200, 200, 200));

    final normalized = await BackgroundCompositor.normalizeForSegmentation(
      img.encodeJpg(image, quality: 95),
    );
    final decoded = img.decodeImage(normalized)!;

    expect(decoded.width, BackgroundCompositor.maxDimension);
    expect(decoded.height, lessThanOrEqualTo(decoded.width));
  });
}
