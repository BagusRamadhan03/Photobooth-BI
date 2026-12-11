import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'background_segmentation_base.dart';

/// Pipeline komposit background yang berjalan di isolate terpisah agar UI
/// tetap responsif ketika memproses foto resolusi tinggi.
class BackgroundCompositor {
  BackgroundCompositor._();

  static const int maxDimension = 1440;

  /// Menormalkan orientasi EXIF dan ukuran foto sebelum dikirim ke ML Kit.
  /// Dengan begitu dimensi masker selalu selaras dengan citra yang dipakai
  /// untuk komposit.
  static Future<Uint8List> normalizeForSegmentation(Uint8List bytes) {
    return compute(_normalizeWorker, bytes);
  }

  static Future<Uint8List?> compose({
    required Uint8List subjectBytes,
    required Uint8List backgroundBytes,
    required SegmentationAlphaMask mask,
  }) {
    if (!mask.isValid || subjectBytes.isEmpty || backgroundBytes.isEmpty) {
      return Future<Uint8List?>.value(null);
    }
    return compute(_composeWorker, <String, Object?>{
      'subject': subjectBytes,
      'background': backgroundBytes,
      'maskWidth': mask.width,
      'maskHeight': mask.height,
      'maskAlpha': mask.alpha,
    });
  }
}

Uint8List _normalizeWorker(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Foto tidak dapat dibaca.');
  }
  var source = img.bakeOrientation(decoded);
  final longest = math.max(source.width, source.height);
  if (longest > BackgroundCompositor.maxDimension) {
    final scale = BackgroundCompositor.maxDimension / longest;
    source = img.copyResize(
      source,
      width: math.max(1, (source.width * scale).round()),
      height: math.max(1, (source.height * scale).round()),
      interpolation: img.Interpolation.linear,
    );
  }
  return img.encodeJpg(source, quality: 94);
}

Uint8List? _composeWorker(Map<String, Object?> args) {
  final subjectBytes = args['subject'] as Uint8List;
  final backgroundBytes = args['background'] as Uint8List;
  final maskWidth = args['maskWidth'] as int;
  final maskHeight = args['maskHeight'] as int;
  final maskAlpha = args['maskAlpha'] as Uint8List;

  if (maskWidth <= 0 || maskHeight <= 0) return null;
  if (maskAlpha.length != maskWidth * maskHeight) return null;

  final decodedSubject = img.decodeImage(subjectBytes);
  final decodedBackground = img.decodeImage(backgroundBytes);
  if (decodedSubject == null || decodedBackground == null) return null;

  final subject = img.bakeOrientation(decodedSubject);
  final width = subject.width;
  final height = subject.height;

  final background = _coverBackground(decodedBackground, width, height);
  final subjectRgba = subject.getBytes(order: img.ChannelOrder.rgba);
  final backgroundRgba = background.getBytes(order: img.ChannelOrder.rgba);
  final output = Uint8List(width * height * 4);

  final sameSizeMask = maskWidth == width && maskHeight == height;
  final scaleX = maskWidth / width;
  final scaleY = maskHeight / height;

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final pixelIndex = y * width + x;
      final offset = pixelIndex * 4;
      double rawAlpha;
      if (sameSizeMask) {
        rawAlpha = maskAlpha[pixelIndex] / 255.0;
      } else {
        rawAlpha = _sampleMask(
          maskAlpha,
          maskWidth,
          maskHeight,
          (x + 0.5) * scaleX - 0.5,
          (y + 0.5) * scaleY - 0.5,
        );
      }

      final alpha = _smoothAlpha(rawAlpha);
      final inverse = 1.0 - alpha;
      output[offset] =
          (subjectRgba[offset] * alpha + backgroundRgba[offset] * inverse)
              .round()
              .clamp(0, 255);
      output[offset + 1] =
          (subjectRgba[offset + 1] * alpha +
                  backgroundRgba[offset + 1] * inverse)
              .round()
              .clamp(0, 255);
      output[offset + 2] =
          (subjectRgba[offset + 2] * alpha +
                  backgroundRgba[offset + 2] * inverse)
              .round()
              .clamp(0, 255);
      output[offset + 3] = 255;
    }
  }

  final composed = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: output.buffer,
    bytesOffset: output.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
    rowStride: width * 4,
  );
  return img.encodeJpg(composed, quality: 92);
}

img.Image _coverBackground(img.Image source, int width, int height) {
  final scale = math.max(width / source.width, height / source.height);
  final resizedWidth = math.max(width, (source.width * scale).ceil());
  final resizedHeight = math.max(height, (source.height * scale).ceil());
  final resized = img.copyResize(
    source,
    width: resizedWidth,
    height: resizedHeight,
    interpolation: img.Interpolation.linear,
  );
  final cropX = math.max(0, (resized.width - width) ~/ 2);
  final cropY = math.max(0, (resized.height - height) ~/ 2);
  return img.copyCrop(
    resized,
    x: cropX,
    y: cropY,
    width: width,
    height: height,
  );
}

double _sampleMask(Uint8List mask, int width, int height, double x, double y) {
  final clampedX = x.clamp(0.0, width - 1.0);
  final clampedY = y.clamp(0.0, height - 1.0);
  final x0 = clampedX.floor();
  final y0 = clampedY.floor();
  final x1 = math.min(x0 + 1, width - 1);
  final y1 = math.min(y0 + 1, height - 1);
  final fx = clampedX - x0;
  final fy = clampedY - y0;

  final topLeft = mask[y0 * width + x0] / 255.0;
  final topRight = mask[y0 * width + x1] / 255.0;
  final bottomLeft = mask[y1 * width + x0] / 255.0;
  final bottomRight = mask[y1 * width + x1] / 255.0;

  final top = topLeft + (topRight - topLeft) * fx;
  final bottom = bottomLeft + (bottomRight - bottomLeft) * fx;
  return top + (bottom - top) * fy;
}

double _smoothAlpha(double value) {
  const low = 0.10;
  const high = 0.78;
  final normalized = ((value - low) / (high - low)).clamp(0.0, 1.0);
  return normalized * normalized * (3 - 2 * normalized);
}
