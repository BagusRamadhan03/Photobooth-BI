import 'dart:typed_data';

/// Hasil segmentasi berupa masker alpha 0-255 seukuran citra input.
class SegmentationAlphaMask {
  const SegmentationAlphaMask({
    required this.width,
    required this.height,
    required this.alpha,
  });

  final int width;
  final int height;
  final Uint8List alpha;

  bool get isValid => width > 0 && height > 0 && alpha.length == width * height;
}

/// Kontrak segmenter agar implementasi web dan native tidak saling bocor.
abstract class BackgroundSegmenter {
  bool get isSupported;

  Future<SegmentationAlphaMask?> segment(Uint8List imageBytes);

  Future<void> close();
}
