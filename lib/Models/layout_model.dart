import 'dart:typed_data';
import 'package:flutter/material.dart';

/// Mode penempatan layer untuk gambar desain frame yang di-import
enum DesignLayerMode {
  background, // Gambar desain di belakang slot foto
  overlay, // Gambar desain PNG berlubang di atas slot foto
}

/// Model Kotak Slot Foto Kustom (Koordinat Persentase 0 - 100 terhadap Kanvas)
class CustomSlotBox {
  final String id;
  final double x; // Posisi horizontal (0 - 100%)
  final double y; // Posisi vertikal (0 - 100%)
  final double w; // Lebar slot (10 - 100%)
  final double h; // Tinggi slot (10 - 100%)
  final double radius; // Lengkungan sudut (px)
  final double rotation; // Rotasi kemiringan (-25 s/d 25 derajat)

  const CustomSlotBox({
    required this.id,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.radius = 8.0,
    this.rotation = 0.0,
  });

  CustomSlotBox copyWith({
    String? id,
    double? x,
    double? y,
    double? w,
    double? h,
    double? radius,
    double? rotation,
  }) {
    return CustomSlotBox(
      id: id ?? this.id,
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
      radius: radius ?? this.radius,
      rotation: rotation ?? this.rotation,
    );
  }
}

/// Model Layout Foto (Mendukung Grid Standar maupun Import Desain Sendiri + Freeform Slot)
class PhotoLayoutModel {
  final String id;
  final String name;
  final int slots;
  final int cols;
  final Color frameColor;
  final Color textColor;
  final String accentTag;
  final String watermark;

  // Properti Khusus Import Desain Sendiri & Visual Slot Editor
  final String? customDesignPresetTheme; // 'y2k-cyber' | 'floral-lace' | 'arcade-overlay'
  final String? customDesignImageUrl; // URL gambar desain yang di-import
  final Uint8List? customDesignBytes; // Bytes gambar dari perangkat lokal user
  final DesignLayerMode designLayerMode;
  final String canvasRatio; // '1:2' | '2:3' | '1:1' | '9:16'
  final List<CustomSlotBox>? customSlots;

  const PhotoLayoutModel({
    required this.id,
    required this.name,
    required this.slots,
    required this.cols,
    required this.frameColor,
    required this.textColor,
    required this.accentTag,
    required this.watermark,
    this.customDesignPresetTheme,
    this.customDesignImageUrl,
    this.customDesignBytes,
    this.designLayerMode = DesignLayerMode.background,
    this.canvasRatio = '2:3',
    this.customSlots,
  });

  bool get hasCustomDesign =>
      customDesignPresetTheme != null ||
      (customDesignImageUrl != null && customDesignImageUrl!.isNotEmpty) ||
      customDesignBytes != null;

  bool get isFreeform => customSlots != null && customSlots!.isNotEmpty;

  double get aspectRatioValue {
    switch (canvasRatio) {
      case '1:2':
        return 1 / 2;
      case '1:1':
        return 1.0;
      case '9:16':
        return 9 / 16;
      case '2:3':
      default:
        return 2 / 3;
    }
  }
}