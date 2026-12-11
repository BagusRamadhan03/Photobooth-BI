import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'package:bussines_intelligence/Models/layout_model.dart';

/// Tingkat kepekaan saat mendeteksi area foto pada gambar frame.
enum SlotDetectionSensitivity { low, medium, high }

/// Sumber kotak slot yang ditemukan.
enum SlotDetectionMethod { alphaHoles, uniformColor, gridFallback }

/// Satu slot dalam koordinat relatif (0.0 - 1.0) terhadap gambar.
class SlotRect {
  final double x;
  final double y;
  final double w;
  final double h;

  const SlotRect({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  double get area => w * h;
  double get right => x + w;
  double get bottom => y + h;

  CustomSlotBox toCustomSlotBox(int index) {
    return CustomSlotBox(
      id: 'slot-${index + 1}',
      x: (x * 100).clamp(0.0, 100.0),
      y: (y * 100).clamp(0.0, 100.0),
      w: (w * 100).clamp(0.0, 100.0),
      h: (h * 100).clamp(0.0, 100.0),
      radius: 0,
      rotation: 0,
    );
  }
}

/// Hasil analisis gambar frame, termasuk mode layer dan status fallback.
class SlotDetectionResult {
  final List<SlotRect> slots;
  final DesignLayerMode layerMode;
  final SlotDetectionMethod method;
  final bool isFallback;
  final bool hasTransparency;
  final int imageWidth;
  final int imageHeight;

  const SlotDetectionResult({
    required this.slots,
    required this.layerMode,
    required this.method,
    required this.isFallback,
    required this.hasTransparency,
    required this.imageWidth,
    required this.imageHeight,
  });

  double get aspectRatio => imageHeight > 0 ? imageWidth / imageHeight : 2 / 3;

  String get summary {
    if (isFallback) {
      return 'Slot diperkirakan dari rasio gambar.';
    }
    final mode = layerMode == DesignLayerMode.overlay
        ? 'Overlay'
        : 'Background';
    return '${slots.length} slot terdeteksi • Mode $mode';
  }
}

class SlotDetectionException implements Exception {
  final String message;

  const SlotDetectionException(this.message);

  @override
  String toString() => message;
}

/// Detektor heuristik area foto pada gambar frame.
///
/// Strategi:
/// 1. Connected component piksel transparan (PNG overlay).
/// 2. Connected component warna seragam/polos (placeholder opaque).
/// 3. Estimasi grid berdasarkan rasio gambar.
class SlotDetector {
  SlotDetector._();

  static const int maxInputBytes = 25 * 1024 * 1024;
  static const int maxPixels = 40000000;
  static const int _analysisMaxSide = 480;

  /// Mengembalikan daftar slot relatif sesuai kontrak pemanggilan.
  static Future<List<SlotRect>> detectSlots(
    Uint8List imageBytes, {
    SlotDetectionSensitivity sensitivity = SlotDetectionSensitivity.medium,
  }) async {
    final result = await analyzeDesign(imageBytes, sensitivity: sensitivity);
    return result.slots;
  }

  /// Menganalisis gambar dan mengembalikan metadata yang dibutuhkan UI.
  static Future<SlotDetectionResult> analyzeDesign(
    Uint8List imageBytes, {
    SlotDetectionSensitivity sensitivity = SlotDetectionSensitivity.medium,
  }) async {
    if (imageBytes.isEmpty) {
      throw const SlotDetectionException('File gambar kosong.');
    }
    if (imageBytes.length > maxInputBytes) {
      throw const SlotDetectionException(
        'File terlalu besar. Pilih gambar di bawah 25 MB.',
      );
    }

    final Map<String, Object?> raw;
    try {
      raw = await compute(_detectWorker, <String, Object?>{
        'bytes': imageBytes,
        'sensitivity': sensitivity.name,
      });
    } catch (error, stack) {
      debugPrint('[SlotDetector] Isolate gagal: $error\n$stack');
      throw const SlotDetectionException(
        'Gambar tidak dapat dianalisis. Coba file PNG atau JPG lain.',
      );
    }

    final error = raw['error'];
    if (error is String) {
      throw SlotDetectionException(error);
    }

    final rawSlots = raw['slots'] as List<dynamic>? ?? const [];
    final slots = rawSlots
        .whereType<List<dynamic>>()
        .map(
          (entry) => SlotRect(
            x: (entry[0] as num).toDouble(),
            y: (entry[1] as num).toDouble(),
            w: (entry[2] as num).toDouble(),
            h: (entry[3] as num).toDouble(),
          ),
        )
        .toList(growable: false);

    final methodName = raw['method'] as String?;
    final method = SlotDetectionMethod.values.firstWhere(
      (value) => value.name == methodName,
      orElse: () => SlotDetectionMethod.gridFallback,
    );
    final layerName = raw['layerMode'] as String?;
    final layerMode = layerName == DesignLayerMode.overlay.name
        ? DesignLayerMode.overlay
        : DesignLayerMode.background;

    return SlotDetectionResult(
      slots: slots,
      layerMode: layerMode,
      method: method,
      isFallback: raw['isFallback'] as bool? ?? false,
      hasTransparency: raw['hasTransparency'] as bool? ?? false,
      imageWidth: (raw['imageWidth'] as num?)?.toInt() ?? 0,
      imageHeight: (raw['imageHeight'] as num?)?.toInt() ?? 0,
    );
  }
}

Map<String, Object?> _detectWorker(Map<String, Object?> args) {
  try {
    final bytes = args['bytes'] as Uint8List;
    final sensitivity = SlotDetectionSensitivity.values.firstWhere(
      (value) => value.name == args['sensitivity'],
      orElse: () => SlotDetectionSensitivity.medium,
    );

    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw const _WorkerFailure(
        'Format gambar tidak didukung. Coba PNG atau JPG.',
      );
    }
    final source = img.bakeOrientation(decoded);
    if (source.width <= 0 || source.height <= 0) {
      throw const _WorkerFailure('Ukuran gambar tidak valid.');
    }
    if (source.width * source.height > SlotDetector.maxPixels) {
      throw const _WorkerFailure(
        'Resolusi gambar terlalu besar. Coba gambar yang lebih kecil.',
      );
    }

    final tuning = _Tuning.forSensitivity(sensitivity);
    final small = _resizeForAnalysis(source);
    final width = small.width;
    final height = small.height;
    final total = width * height;
    final rgba = small.getBytes(order: img.ChannelOrder.rgba);

    final hasTransparency = source.hasAlpha && _countTransparent(rgba, 250) > 0;
    final alphaCoverage = source.hasAlpha
        ? _countTransparent(rgba, tuning.alphaCutoff) / total.toDouble()
        : 0.0;

    var boxes = <_Box>[];
    var method = SlotDetectionMethod.alphaHoles;
    var layerMode = DesignLayerMode.overlay;
    var isFallback = false;

    if (hasTransparency && alphaCoverage >= tuning.minAlphaCoverage) {
      boxes = _alphaCandidates(
        rgba: rgba,
        width: width,
        height: height,
        tuning: tuning,
      );
    }

    if (boxes.isEmpty) {
      method = SlotDetectionMethod.uniformColor;
      layerMode = DesignLayerMode.background;
      boxes = _uniformColorCandidates(
        rgba: rgba,
        width: width,
        height: height,
        tuning: tuning,
      );
    }

    if (boxes.isEmpty) {
      method = SlotDetectionMethod.gridFallback;
      layerMode = DesignLayerMode.background;
      isFallback = true;
      boxes = _fallbackCandidates(source.width / source.height);
    }

    final cleaned = _finalizeCandidates(boxes, mergeColors: false);
    if (cleaned.isEmpty) {
      throw const _WorkerFailure(
        'Area foto tidak ditemukan. Gunakan Atur manual.',
      );
    }

    return <String, Object?>{
      'slots': cleaned
          .map((box) => <double>[box.x, box.y, box.w, box.h])
          .toList(growable: false),
      'method': method.name,
      'layerMode': layerMode.name,
      'isFallback': isFallback,
      'hasTransparency': hasTransparency,
      'imageWidth': source.width,
      'imageHeight': source.height,
    };
  } on _WorkerFailure catch (error) {
    return <String, Object?>{'error': error.message};
  } catch (error, stack) {
    debugPrint('[SlotDetector] Analisis gagal: $error\n$stack');
    return <String, Object?>{
      'error': 'Gambar tidak dapat dianalisis. Coba file lain.',
    };
  }
}

class _WorkerFailure implements Exception {
  final String message;

  const _WorkerFailure(this.message);
}

class _Tuning {
  final int alphaCutoff;
  final double minAlphaCoverage;
  final double minSlotArea;
  final double colorTolerance;
  final double minBoxArea;

  const _Tuning({
    required this.alphaCutoff,
    required this.minAlphaCoverage,
    required this.minSlotArea,
    required this.colorTolerance,
    required this.minBoxArea,
  });

  factory _Tuning.forSensitivity(SlotDetectionSensitivity sensitivity) {
    switch (sensitivity) {
      case SlotDetectionSensitivity.low:
        return const _Tuning(
          alphaCutoff: 24,
          minAlphaCoverage: 0.01,
          minSlotArea: 0.04,
          colorTolerance: 14,
          minBoxArea: 0.04,
        );
      case SlotDetectionSensitivity.medium:
        return const _Tuning(
          alphaCutoff: 64,
          minAlphaCoverage: 0.005,
          minSlotArea: 0.03,
          colorTolerance: 24,
          minBoxArea: 0.03,
        );
      case SlotDetectionSensitivity.high:
        return const _Tuning(
          alphaCutoff: 112,
          minAlphaCoverage: 0.002,
          minSlotArea: 0.02,
          colorTolerance: 40,
          minBoxArea: 0.02,
        );
    }
  }
}

class _Rgb {
  final int r;
  final int g;
  final int b;

  const _Rgb(this.r, this.g, this.b);
}

class _Box {
  final double x;
  final double y;
  final double w;
  final double h;
  final int pixelCount;
  final _Rgb meanColor;

  const _Box({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.pixelCount,
    required this.meanColor,
  });

  double get area => w * h;
  double get right => x + w;
  double get bottom => y + h;
}

img.Image _resizeForAnalysis(img.Image source) {
  final longest = math.max(source.width, source.height);
  if (longest <= SlotDetector._analysisMaxSide) return source;
  final scale = SlotDetector._analysisMaxSide / longest;
  return img.copyResize(
    source,
    width: math.max(1, (source.width * scale).round()),
    height: math.max(1, (source.height * scale).round()),
    interpolation: img.Interpolation.linear,
  );
}

int _countTransparent(Uint8List rgba, int cutoff) {
  var count = 0;
  for (var i = 3; i < rgba.length; i += 4) {
    if (rgba[i] < cutoff) count++;
  }
  return count;
}

List<_Box> _alphaCandidates({
  required Uint8List rgba,
  required int width,
  required int height,
  required _Tuning tuning,
}) {
  final total = width * height;
  final visited = Uint8List(total);
  final queue = Int32List(total);
  final candidates = <_Box>[];

  for (var start = 0; start < total; start++) {
    if (visited[start] != 0 || rgba[start * 4 + 3] >= tuning.alphaCutoff) {
      continue;
    }

    var head = 0;
    var tail = 0;
    queue[tail++] = start;
    visited[start] = 1;
    var minX = start % width;
    var maxX = minX;
    var minY = start ~/ width;
    var maxY = minY;
    var count = 0;

    while (head < tail) {
      final index = queue[head++];
      final x = index % width;
      final y = index ~/ width;
      count++;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;

      void visit(int nx, int ny) {
        if (nx < 0 || ny < 0 || nx >= width || ny >= height) return;
        final next = ny * width + nx;
        if (visited[next] != 0) return;
        if (rgba[next * 4 + 3] >= tuning.alphaCutoff) return;
        visited[next] = 1;
        queue[tail++] = next;
      }

      visit(x - 1, y);
      visit(x + 1, y);
      visit(x, y - 1);
      visit(x, y + 1);
    }

    if (minX <= 0 || minY <= 0 || maxX >= width - 1 || maxY >= height - 1) {
      continue;
    }
    if (count < tuning.minSlotArea * total) continue;

    final boxW = maxX - minX + 1;
    final boxH = maxY - minY + 1;
    if (boxW < math.max(3, (width * 0.03).round()) ||
        boxH < math.max(3, (height * 0.03).round())) {
      continue;
    }
    final aspect = boxW / boxH;
    if (aspect < 0.12 || aspect > 8.5) continue;
    if (count / (boxW * boxH) < 0.5) continue;

    candidates.add(
      _makeBox(
        minX: minX,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        width: width,
        height: height,
        pixelCount: count,
        meanColor: const _Rgb(0, 0, 0),
      ),
    );
  }

  return _finalizeCandidates(candidates, mergeColors: false);
}

List<_Box> _uniformColorCandidates({
  required Uint8List rgba,
  required int width,
  required int height,
  required _Tuning tuning,
}) {
  final total = width * height;
  final quantized = Uint16List(total);
  for (var i = 0; i < total; i++) {
    final offset = i * 4;
    quantized[i] =
        ((rgba[offset] >> 3) << 10) |
        ((rgba[offset + 1] >> 3) << 5) |
        (rgba[offset + 2] >> 3);
  }

  final borderColor = _dominantBorderColor(rgba, width, height);
  final visited = Uint8List(total);
  final queue = Int32List(total);
  final candidates = <_Box>[];

  for (var start = 0; start < total; start++) {
    if (visited[start] != 0) continue;

    final seedOffset = start * 4;
    final seedR = rgba[seedOffset];
    final seedG = rgba[seedOffset + 1];
    final seedB = rgba[seedOffset + 2];
    final seedBucket = quantized[start];

    var head = 0;
    var tail = 0;
    queue[tail++] = start;
    visited[start] = 1;
    var minX = start % width;
    var maxX = minX;
    var minY = start ~/ width;
    var maxY = minY;
    var count = 0;
    var sumR = 0;
    var sumG = 0;
    var sumB = 0;

    while (head < tail) {
      final index = queue[head++];
      final x = index % width;
      final y = index ~/ width;
      final offset = index * 4;
      count++;
      sumR += rgba[offset];
      sumG += rgba[offset + 1];
      sumB += rgba[offset + 2];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;

      void visit(int nx, int ny) {
        if (nx < 0 || ny < 0 || nx >= width || ny >= height) return;
        final next = ny * width + nx;
        if (visited[next] != 0) return;
        final nextOffset = next * 4;
        final sameBucket = quantized[next] == seedBucket;
        final distance = _colorDistanceRgb(
          rgba[nextOffset],
          rgba[nextOffset + 1],
          rgba[nextOffset + 2],
          seedR,
          seedG,
          seedB,
        );
        if (!sameBucket && distance > tuning.colorTolerance) return;
        visited[next] = 1;
        queue[tail++] = next;
      }

      visit(x - 1, y);
      visit(x + 1, y);
      visit(x, y - 1);
      visit(x, y + 1);
    }

    if (minX <= 0 || minY <= 0 || maxX >= width - 1 || maxY >= height - 1) {
      continue;
    }
    if (count < tuning.minBoxArea * total) continue;

    final boxW = maxX - minX + 1;
    final boxH = maxY - minY + 1;
    if (boxW < math.max(3, (width * 0.04).round()) ||
        boxH < math.max(3, (height * 0.03).round())) {
      continue;
    }
    final aspect = boxW / boxH;
    if (aspect < 0.12 || aspect > 8.5) continue;
    if (count / (boxW * boxH) < 0.68) continue;

    final mean = _Rgb(
      (sumR / count).round(),
      (sumG / count).round(),
      (sumB / count).round(),
    );
    if (count / total > 0.82) continue;
    if (_colorDistance(mean, borderColor) <
        math.max(18.0, tuning.colorTolerance * 0.6)) {
      continue;
    }

    candidates.add(
      _makeBox(
        minX: minX,
        maxX: maxX,
        minY: minY,
        maxY: maxY,
        width: width,
        height: height,
        pixelCount: count,
        meanColor: mean,
      ),
    );
  }

  return _finalizeCandidates(candidates, mergeColors: true);
}

_Box _makeBox({
  required int minX,
  required int maxX,
  required int minY,
  required int maxY,
  required int width,
  required int height,
  required int pixelCount,
  required _Rgb meanColor,
}) {
  final x = (minX / width).clamp(0.0, 1.0).toDouble();
  final y = (minY / height).clamp(0.0, 1.0).toDouble();
  final w = ((maxX - minX + 1) / width).clamp(0.0, 1.0 - x).toDouble();
  final h = ((maxY - minY + 1) / height).clamp(0.0, 1.0 - y).toDouble();
  return _Box(
    x: x,
    y: y,
    w: w,
    h: h,
    pixelCount: pixelCount,
    meanColor: meanColor,
  );
}

List<_Box> _fallbackCandidates(double aspectRatio) {
  late final int count;
  late final int cols;
  if (aspectRatio < 0.58) {
    count = 4;
    cols = 1;
  } else if (aspectRatio < 0.8) {
    count = 3;
    cols = 1;
  } else if (aspectRatio < 1.05) {
    count = 2;
    cols = 1;
  } else {
    count = 4;
    cols = 2;
  }

  const pad = 0.04;
  const gap = 0.02;
  final rows = (count / cols).ceil();
  final slotW = (1 - pad * 2 - gap * (cols - 1)) / cols;
  final slotH = (1 - pad * 2 - gap * (rows - 1)) / rows;

  return List<_Box>.generate(count, (index) {
    final col = index % cols;
    final row = index ~/ cols;
    return _Box(
      x: pad + col * (slotW + gap),
      y: pad + row * (slotH + gap),
      w: slotW,
      h: slotH,
      pixelCount: 0,
      meanColor: const _Rgb(0, 0, 0),
    );
  });
}

List<_Box> _finalizeCandidates(List<_Box> input, {required bool mergeColors}) {
  if (input.isEmpty) return const [];

  final sorted = List<_Box>.from(input)
    ..sort((a, b) => b.area.compareTo(a.area));
  final merged = <_Box>[];

  for (final box in sorted) {
    var handled = false;
    for (var i = 0; i < merged.length; i++) {
      final other = merged[i];
      if (_isDuplicate(box, other)) {
        handled = true;
        break;
      }
      if (_isNear(box, other, mergeColors: mergeColors)) {
        merged[i] = _merge(box, other);
        handled = true;
        break;
      }
    }
    if (!handled) merged.add(box);
  }

  merged.sort((a, b) => b.area.compareTo(a.area));
  final clean = <_Box>[];
  for (final box in merged) {
    var overlaps = false;
    for (final other in clean) {
      final overlap = _intersection(box, other);
      if (overlap.width > 0.002 && overlap.height > 0.002) {
        overlaps = true;
        break;
      }
    }
    if (!overlaps) clean.add(box);
  }

  final limited = clean.take(6).toList();
  limited.sort(_compareReadingOrder);
  return limited;
}

bool _isDuplicate(_Box a, _Box b) {
  final overlap = _intersection(a, b);
  if (overlap.width <= 0 || overlap.height <= 0) return false;
  final overlapArea = overlap.width * overlap.height;
  final smallest = math.min(a.area, b.area);
  return smallest > 0 && overlapArea / smallest >= 0.7;
}

bool _isNear(_Box a, _Box b, {required bool mergeColors}) {
  if (mergeColors) {
    if (_colorDistance(a.meanColor, b.meanColor) > 28) return false;
  }
  const gap = 0.005;
  final overlapX = math.min(a.right, b.right) - math.max(a.x, b.x);
  final overlapY = math.min(a.bottom, b.bottom) - math.max(a.y, b.y);
  return overlapX >= -gap && overlapY >= -gap;
}

_Box _merge(_Box a, _Box b) {
  final x = math.min(a.x, b.x);
  final y = math.min(a.y, b.y);
  final right = math.max(a.right, b.right);
  final bottom = math.max(a.bottom, b.bottom);
  final totalPixels = a.pixelCount + b.pixelCount;
  final mean = totalPixels == 0
      ? const _Rgb(0, 0, 0)
      : _Rgb(
          ((a.meanColor.r * a.pixelCount + b.meanColor.r * b.pixelCount) /
                  totalPixels)
              .round(),
          ((a.meanColor.g * a.pixelCount + b.meanColor.g * b.pixelCount) /
                  totalPixels)
              .round(),
          ((a.meanColor.b * a.pixelCount + b.meanColor.b * b.pixelCount) /
                  totalPixels)
              .round(),
        );
  return _Box(
    x: x,
    y: y,
    w: right - x,
    h: bottom - y,
    pixelCount: totalPixels,
    meanColor: mean,
  );
}

({double width, double height}) _intersection(_Box a, _Box b) {
  final left = math.max(a.x, b.x);
  final top = math.max(a.y, b.y);
  final right = math.min(a.right, b.right);
  final bottom = math.min(a.bottom, b.bottom);
  return (
    width: math.max(0.0, right - left),
    height: math.max(0.0, bottom - top),
  );
}

int _compareReadingOrder(_Box a, _Box b) {
  final deltaY = a.y - b.y;
  if (deltaY.abs() > 0.02) return deltaY < 0 ? -1 : 1;
  final deltaX = a.x - b.x;
  if (deltaX.abs() < 1e-9) return 0;
  return deltaX < 0 ? -1 : 1;
}

_Rgb _dominantBorderColor(Uint8List rgba, int width, int height) {
  final counts = <int, int>{};
  final sums = <int, List<int>>{};
  final band = math.max(1, math.min(width, height) ~/ 50);

  void sample(int x, int y) {
    final offset = (y * width + x) * 4;
    final r = rgba[offset];
    final g = rgba[offset + 1];
    final b = rgba[offset + 2];
    final bucket = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3);
    counts[bucket] = (counts[bucket] ?? 0) + 1;
    final sum = sums.putIfAbsent(bucket, () => <int>[0, 0, 0]);
    sum[0] += r;
    sum[1] += g;
    sum[2] += b;
  }

  for (var y = 0; y < band; y++) {
    for (var x = 0; x < width; x++) {
      sample(x, y);
      sample(x, height - 1 - y);
    }
  }
  for (var x = 0; x < band; x++) {
    for (var y = band; y < height - band; y++) {
      sample(x, y);
      sample(width - 1 - x, y);
    }
  }

  var bestBucket = 0;
  var bestCount = -1;
  for (final entry in counts.entries) {
    if (entry.value > bestCount) {
      bestCount = entry.value;
      bestBucket = entry.key;
    }
  }
  if (bestCount <= 0) return const _Rgb(0, 0, 0);
  final sum = sums[bestBucket]!;
  return _Rgb(
    (sum[0] / bestCount).round(),
    (sum[1] / bestCount).round(),
    (sum[2] / bestCount).round(),
  );
}

double _colorDistance(_Rgb a, _Rgb b) {
  return _colorDistanceRgb(a.r, a.g, a.b, b.r, b.g, b.b);
}

double _colorDistanceRgb(int r1, int g1, int b1, int r2, int g2, int b2) {
  final dr = r1 - r2;
  final dg = g1 - g2;
  final db = b1 - b2;
  return math.sqrt((dr * dr + dg * dg + db * db).toDouble());
}
