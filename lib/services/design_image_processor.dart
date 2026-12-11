import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class PreparedDesignImage {
  final Uint8List bytes;
  final int width;
  final int height;
  final bool resized;

  const PreparedDesignImage({
    required this.bytes,
    required this.width,
    required this.height,
    required this.resized,
  });

  double get aspectRatio => height > 0 ? width / height : 2 / 3;
}

class DesignImageException implements Exception {
  final String message;

  const DesignImageException(this.message);

  @override
  String toString() => message;
}

/// Menyiapkan gambar frame agar ukurannya aman untuk disimpan permanen,
/// tanpa menghilangkan alpha pada frame overlay.
class DesignImageProcessor {
  DesignImageProcessor._();

  static const int maxInputBytes = 25 * 1024 * 1024;
  static const int maxPixels = 40000000;
  static const int maxDimension = 2400;
  static const int maxStoredBytes = 2400000;

  static Future<PreparedDesignImage> prepare(
    Uint8List imageBytes, {
    required bool preserveAlpha,
  }) async {
    if (imageBytes.isEmpty) {
      throw const DesignImageException('File gambar kosong.');
    }
    if (imageBytes.length > maxInputBytes) {
      throw const DesignImageException(
        'File terlalu besar. Pilih gambar di bawah 25 MB.',
      );
    }

    final Map<String, Object?> raw;
    try {
      raw = await compute(_prepareWorker, <String, Object?>{
        'bytes': imageBytes,
        'preserveAlpha': preserveAlpha,
      });
    } catch (error, stack) {
      debugPrint('[DesignImage] Isolate gagal: $error\n$stack');
      throw const DesignImageException(
        'Gambar gagal dikompres. Coba file lain.',
      );
    }

    final error = raw['error'];
    if (error is String) {
      throw DesignImageException(error);
    }

    final bytes = raw['bytes'];
    if (bytes is! Uint8List || bytes.isEmpty) {
      throw const DesignImageException(
        'Gambar kosong setelah diproses. Coba file lain.',
      );
    }

    return PreparedDesignImage(
      bytes: bytes,
      width: (raw['width'] as num?)?.toInt() ?? 0,
      height: (raw['height'] as num?)?.toInt() ?? 0,
      resized: raw['resized'] as bool? ?? false,
    );
  }
}

Map<String, Object?> _prepareWorker(Map<String, Object?> args) {
  try {
    final bytes = args['bytes'] as Uint8List;
    final preserveAlpha = args['preserveAlpha'] as bool? ?? false;

    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const _ImageWorkerFailure(
        'Format gambar tidak didukung. Coba PNG atau JPG.',
      );
    }
    final source = img.bakeOrientation(decoded);
    if (source.width <= 0 || source.height <= 0) {
      throw const _ImageWorkerFailure('Ukuran gambar tidak valid.');
    }
    if (source.width * source.height > DesignImageProcessor.maxPixels) {
      throw const _ImageWorkerFailure(
        'Resolusi gambar terlalu besar. Coba gambar yang lebih kecil.',
      );
    }

    final originalWidth = source.width;
    final originalHeight = source.height;

    var maxDimension = DesignImageProcessor.maxDimension;
    late img.Image rendered;
    late Uint8List encoded;

    for (var attempt = 0; attempt < 8; attempt++) {
      rendered = _resizeToMaxDimension(source, maxDimension);
      final quality = attempt < 2
          ? 91
          : attempt < 4
          ? 84
          : 78;
      encoded = preserveAlpha
          ? img.encodePng(rendered, level: 6)
          : img.encodeJpg(rendered, quality: quality);

      if (encoded.length <= DesignImageProcessor.maxStoredBytes) break;
      if (maxDimension <= 1200) break;
      maxDimension = math.max(1200, (maxDimension * 0.85).round());
    }

    return <String, Object?>{
      'bytes': encoded,
      'width': rendered.width,
      'height': rendered.height,
      'resized':
          rendered.width != originalWidth || rendered.height != originalHeight,
    };
  } on _ImageWorkerFailure catch (error) {
    return <String, Object?>{'error': error.message};
  } catch (error, stack) {
    debugPrint('[DesignImage] Kompresi gagal: $error\n$stack');
    return <String, Object?>{'error': 'Gambar gagal diproses. Coba file lain.'};
  }
}

img.Image _resizeToMaxDimension(img.Image source, int maxDimension) {
  final longest = math.max(source.width, source.height);
  if (longest <= maxDimension) return source;
  final scale = maxDimension / longest;
  return img.copyResize(
    source,
    width: math.max(1, (source.width * scale).round()),
    height: math.max(1, (source.height * scale).round()),
    interpolation: img.Interpolation.linear,
  );
}

class _ImageWorkerFailure implements Exception {
  final String message;

  const _ImageWorkerFailure(this.message);
}
