import 'dart:typed_data';

import 'background_segmentation_base.dart';

class _UnsupportedBackgroundSegmenter implements BackgroundSegmenter {
  @override
  bool get isSupported => false;

  @override
  Future<SegmentationAlphaMask?> segment(Uint8List imageBytes) async => null;

  @override
  Future<void> close() async {}
}

BackgroundSegmenter createBackgroundSegmenter() =>
    _UnsupportedBackgroundSegmenter();

bool get isBackgroundSegmentationSupported => false;
