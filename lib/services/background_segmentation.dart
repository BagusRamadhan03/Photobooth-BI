import 'background_segmentation_base.dart';
import 'background_segmentation_stub.dart'
    if (dart.library.io) 'background_segmentation_mlkit.dart'
    as implementation;

export 'background_segmentation_base.dart';

BackgroundSegmenter createBackgroundSegmenter() =>
    implementation.createBackgroundSegmenter();

bool get isBackgroundSegmentationSupported =>
    implementation.isBackgroundSegmentationSupported;
