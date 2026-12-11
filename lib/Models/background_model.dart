import 'package:flutter/material.dart';

/// Background virtual bawaan aplikasi. Aset disimpan lokal agar demo tetap
/// berjalan tanpa koneksi internet.
class PhotoBackgroundPreset {
  const PhotoBackgroundPreset({
    required this.id,
    required this.name,
    required this.assetPath,
    required this.accent,
  });

  final String id;
  final String name;
  final String assetPath;
  final Color accent;

  bool get isValid => id.isNotEmpty && assetPath.isNotEmpty;
}
