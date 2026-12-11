import 'package:flutter/material.dart';

/// Mode kamera studio: tanpa background atau dengan background virtual.
enum CameraMode {
  withoutBackground(
    storageValue: 'without-background',
    title: 'Tanpa Background',
    shortLabel: 'Original',
    description: 'Foto studio tetap memakai latar belakang asli dari kamera.',
    icon: Icons.camera_rounded,
  ),
  withBackground(
    storageValue: 'with-background',
    title: 'Dengan Background',
    shortLabel: 'AI Background',
    description: 'Objek utama dipisahkan otomatis dengan ML Kit lalu ditempel ke background pilihan.',
    icon: Icons.wallpaper_rounded,
  );

  const CameraMode({
    required this.storageValue,
    required this.title,
    required this.shortLabel,
    required this.description,
    required this.icon,
  });

  final String storageValue;
  final String title;
  final String shortLabel;
  final String description;
  final IconData icon;

  bool get usesVirtualBackground => this == CameraMode.withBackground;

  static CameraMode fromStorage(String? value) {
    if (value == null) return CameraMode.withoutBackground;
    for (final mode in CameraMode.values) {
      if (mode.storageValue == value || mode.name == value) return mode;
    }
    return CameraMode.withoutBackground;
  }
}
