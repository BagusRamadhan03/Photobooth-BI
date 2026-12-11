import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:bussines_intelligence/services/design_image_processor.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('resize gambar besar dan mempertahankan alpha PNG', () async {
    final image = img.Image(width: 2800, height: 1800, numChannels: 4);
    img.fill(image, color: img.ColorRgba8(24, 32, 48, 140));
    final source = Uint8List.fromList(img.encodePng(image));

    final prepared = await DesignImageProcessor.prepare(
      source,
      preserveAlpha: true,
    );

    expect(prepared.width, lessThanOrEqualTo(2400));
    expect(prepared.height, lessThanOrEqualTo(2400));
    expect(prepared.resized, isTrue);
    expect(prepared.bytes.sublist(0, 8), const [
      137,
      80,
      78,
      71,
      13,
      10,
      26,
      10,
    ]);
    final decoded = img.decodeImage(prepared.bytes)!;
    expect(decoded.hasAlpha, isTrue);
  });

  test('gambar opaque dikompres sebagai JPEG tanpa alpha', () async {
    final image = img.Image(width: 1200, height: 900, numChannels: 3);
    img.fill(image, color: img.ColorRgb8(210, 180, 150));
    final source = Uint8List.fromList(img.encodePng(image));

    final prepared = await DesignImageProcessor.prepare(
      source,
      preserveAlpha: false,
    );

    expect(prepared.bytes[0], 0xFF);
    expect(prepared.bytes[1], 0xD8);
    final decoded = img.decodeImage(prepared.bytes)!;
    expect(decoded.hasAlpha, isFalse);
  });
}
