import 'package:flutter/material.dart';

import '../Models/background_model.dart';

/// Delapan background pastel lokal untuk mode "Dengan Background".
class BackgroundPresets {
  BackgroundPresets._();

  static const List<PhotoBackgroundPreset> all = [
    PhotoBackgroundPreset(
      id: 'pastel-pink',
      name: 'Pastel Pink',
      assetPath: 'assets/backgrounds/bg-pastel-pink.png',
      accent: Color(0xFFFB7185),
    ),
    PhotoBackgroundPreset(
      id: 'mint-sky',
      name: 'Mint Sky',
      assetPath: 'assets/backgrounds/bg-mint-sky.png',
      accent: Color(0xFF2DD4BF),
    ),
    PhotoBackgroundPreset(
      id: 'peach-cream',
      name: 'Peach Cream',
      assetPath: 'assets/backgrounds/bg-peach-cream.png',
      accent: Color(0xFFFB923C),
    ),
    PhotoBackgroundPreset(
      id: 'lilac-dream',
      name: 'Lilac Dream',
      assetPath: 'assets/backgrounds/bg-lilac-dream.png',
      accent: Color(0xFFA78BFA),
    ),
    PhotoBackgroundPreset(
      id: 'polka-dots',
      name: 'Polka Dots',
      assetPath: 'assets/backgrounds/bg-polka-dots.png',
      accent: Color(0xFFF472B6),
    ),
    PhotoBackgroundPreset(
      id: 'candy-stripes',
      name: 'Candy Stripes',
      assetPath: 'assets/backgrounds/bg-candy-stripes.png',
      accent: Color(0xFF60A5FA),
    ),
    PhotoBackgroundPreset(
      id: 'hearts',
      name: 'Hearts',
      assetPath: 'assets/backgrounds/bg-hearts.png',
      accent: Color(0xFFE879F9),
    ),
    PhotoBackgroundPreset(
      id: 'solid-cream',
      name: 'Solid Cream',
      assetPath: 'assets/backgrounds/bg-solid-cream.png',
      accent: Color(0xFFF59E0B),
    ),
  ];

  static PhotoBackgroundPreset byId(String? id) {
    return all.firstWhere((item) => item.id == id, orElse: () => all.first);
  }

  static bool contains(String? id) {
    return all.any((item) => item.id == id);
  }
}
