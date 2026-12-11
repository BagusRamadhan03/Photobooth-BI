import 'package:flutter/material.dart';

/// Palet warna utama Baroedak Photobooth — Soft Pastel K-Booth.
class AppColors {
  AppColors._();

  static const background = Color(0xFFFFF8F5);
  static const backgroundBlush = Color(0xFFFFF1F2);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFFFF7FA);
  static const surfaceMuted = Color(0xFFFCE7F3);
  static const surfaceLavender = Color(0xFFF3EEFF);

  static const ink = Color(0xFF2D2430);
  static const inkSoft = Color(0xFF6D5D69);
  static const inkFaint = Color(0xFFA4939F);

  static const primary = Color(0xFFFB7185);
  static const primaryDeep = Color(0xFFE11D48);
  static const lavender = Color(0xFFA78BFA);
  static const lavenderDeep = Color(0xFF7C3AED);
  static const mint = Color(0xFF5EEAD4);
  static const mintDeep = Color(0xFF14B8A6);
  static const peach = Color(0xFFFDBA74);
  static const sky = Color(0xFF7DD3FC);
  static const butter = Color(0xFFFDE68A);

  static const border = Color(0xFFF1DFE6);
  static const borderStrong = Color(0xFFE7C9D4);
  static const danger = Color(0xFFEF4444);
  static const success = Color(0xFF10B981);
  static const dark = Color(0xFF1F1A26);
  static const darkSoft = Color(0xFF2A2233);

  static const primaryGradient = LinearGradient(
    colors: [Color(0xFFFB7185), Color(0xFFA78BFA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const pastelGradient = LinearGradient(
    colors: [Color(0xFFFFE4E6), Color(0xFFFCE7F3), Color(0xFFEDE9FE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const mintGradient = LinearGradient(
    colors: [Color(0xFFCCFBF1), Color(0xFFE0F2FE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const softShadow = [
    BoxShadow(
      color: Color(0x14A855F7),
      blurRadius: 28,
      offset: Offset(0, 14),
    ),
  ];
}
