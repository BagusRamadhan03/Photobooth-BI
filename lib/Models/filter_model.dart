import 'package:flutter/material.dart';

/// Model Preset Filter & Efek Kamera
class PhotoFilterPreset {
  final String id;
  final String name;
  final String badge;
  final String description;
  final Color overlayTint;
  final double defaultBrightness; // 60 - 150 (%)
  final double defaultContrast; // 60 - 160 (%)
  final double defaultSaturation; // 0 - 200 (%)
  final double defaultSepia; // 0 - 100 (%)

  const PhotoFilterPreset({
    required this.id,
    required this.name,
    required this.badge,
    required this.description,
    required this.overlayTint,
    this.defaultBrightness = 100,
    this.defaultContrast = 100,
    this.defaultSaturation = 100,
    this.defaultSepia = 0,
  });

  /// Menghasilkan matriks warna 4x5 untuk widget [ColorFiltered] di View
  List<double> buildColorMatrix({
    double? brightness,
    double? contrast,
    double? saturation,
    double? sepia,
  }) {
    final b = (brightness ?? defaultBrightness) / 100.0;
    final c = (contrast ?? defaultContrast) / 100.0;
    final s = (saturation ?? defaultSaturation) / 100.0;
    final sep = (sepia ?? defaultSepia) / 100.0;

    const lumR = 0.2126;
    const lumG = 0.7152;
    const lumB = 0.0722;

    final sr = (1 - s) * lumR;
    final sg = (1 - s) * lumG;
    final sb = (1 - s) * lumB;

    final scale = c * b;
    final offset = 128.0 * (1.0 - c);

    double rR = (sr + s) * scale + (sep * 0.25);
    double rG = sg * scale + (sep * 0.20);
    double rB = sb * scale;

    double gR = sr * scale + (sep * 0.10);
    double gG = (sg + s) * scale + (sep * 0.12);
    double gB = sb * scale;

    double bR = sr * scale;
    double bG = sg * scale;
    double bB = (sb + s) * scale * (1.0 - sep * 0.25);

    return <double>[
      rR,
      rG,
      rB,
      0,
      offset,
      gR,
      gG,
      gB,
      0,
      offset,
      bR,
      bG,
      bB,
      0,
      offset,
      0,
      0,
      0,
      1,
      0,
    ];
  }
}
