import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:path_provider/path_provider.dart';

import 'background_segmentation_base.dart';

/// Implementasi native (Android/iOS) memakai ML Kit Selfie Segmentation.
class MlKitBackgroundSegmenter implements BackgroundSegmenter {
  SelfieSegmenter? _segmenter;

  @override
  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<SegmentationAlphaMask?> segment(Uint8List imageBytes) async {
    if (!isSupported || imageBytes.isEmpty) return null;

    debugPrint('[Background] Memulai segmentasi ${imageBytes.length} bytes');
    final directory = await getTemporaryDirectory();
    final tempFile = File(
      '${directory.path}/baroedak_segment_${DateTime.now().microsecondsSinceEpoch}.jpg',
    );

    try {
      await tempFile.writeAsBytes(imageBytes, flush: true);
      final segmenter = _segmenter ??= SelfieSegmenter(
        mode: SegmenterMode.single,
        enableRawSizeMask: false,
      );
      final result = await segmenter
          .processImage(InputImage.fromFilePath(tempFile.path))
          .timeout(const Duration(seconds: 15));
      if (result == null) {
        debugPrint('[Background] ML Kit mengembalikan mask null');
        return null;
      }

      final alpha = Uint8List(result.confidences.length);
      for (var i = 0; i < result.confidences.length; i++) {
        final value = (result.confidences[i] * 255).round();
        alpha[i] = value < 0 ? 0 : (value > 255 ? 255 : value);
      }
      debugPrint('[Background] Mask diterima ${result.width}x${result.height}');
      return SegmentationAlphaMask(
        width: result.width,
        height: result.height,
        alpha: alpha,
      );
    } catch (error, stack) {
      debugPrint('[Background] Segmentasi gagal: $error\n$stack');
      return null;
    } finally {
      try {
        if (await tempFile.exists()) await tempFile.delete();
      } catch (error) {
        debugPrint('[Background] Gagal hapus temp: $error');
      }
    }
  }

  @override
  Future<void> close() async {
    final segmenter = _segmenter;
    _segmenter = null;
    if (segmenter == null) return;
    try {
      await segmenter.close();
    } catch (error) {
      debugPrint('[Background] Gagal menutup segmenter: $error');
    }
  }
}

BackgroundSegmenter createBackgroundSegmenter() => MlKitBackgroundSegmenter();

bool get isBackgroundSegmentationSupported =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);
