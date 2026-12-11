import 'dart:convert';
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

  Map<String, dynamic> toJson() => {
    'id': id,
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    'radius': radius,
    'rotation': rotation,
  };

  factory CustomSlotBox.fromJson(Map<String, dynamic> json) {
    return CustomSlotBox(
      id: json['id'] as String? ?? 'slot',
      x: (json['x'] as num?)?.toDouble() ?? 10.0,
      y: (json['y'] as num?)?.toDouble() ?? 10.0,
      w: (json['w'] as num?)?.toDouble() ?? 35.0,
      h: (json['h'] as num?)?.toDouble() ?? 25.0,
      radius: (json['radius'] as num?)?.toDouble() ?? 0.0,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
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
  final String?
  customDesignPresetTheme; // 'y2k-cyber' | 'floral-lace' | 'arcade-overlay'
  final Uint8List? customDesignBytes; // Bytes gambar dari perangkat lokal user
  final double? customAspectRatio; // Rasio persis sesuai dimensi gambar asli
  final DesignLayerMode designLayerMode;
  final String
  canvasRatio; // '1:2' | '2:3' | '1:1' | '9:16' | '3:2' | '4:5' | 'Asli'
  final List<CustomSlotBox>? customSlots;
  final bool showDateCaption;
  final bool isCustom;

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
    this.customDesignBytes,
    this.customAspectRatio,
    this.designLayerMode = DesignLayerMode.background,
    this.canvasRatio = '2:3',
    this.customSlots,
    this.showDateCaption = false,
    this.isCustom = false,
  });

  bool get hasCustomDesign =>
      customDesignPresetTheme != null || customDesignBytes != null;

  bool get isFreeform => customSlots != null && customSlots!.isNotEmpty;

  double get aspectRatioValue {
    if (customAspectRatio != null && customAspectRatio! > 0) {
      return customAspectRatio!;
    }
    return parseAspectRatio(canvasRatio);
  }

  /// Mendukung rasio bebas seperti `3:2`, `4:5`, atau `16:9`.
  static double parseAspectRatio(String ratio, {double fallback = 2 / 3}) {
    final parts = ratio.trim().split(':');
    if (parts.length == 2) {
      final width = double.tryParse(parts[0].trim());
      final height = double.tryParse(parts[1].trim());
      if (width != null && height != null && width > 0 && height > 0) {
        return width / height;
      }
    }
    switch (ratio.trim()) {
      case '1:2':
        return 1 / 2;
      case '1:1':
        return 1.0;
      case '9:16':
        return 9 / 16;
      case '2:3':
        return 2 / 3;
      default:
        return fallback;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slots': slots,
    'cols': cols,
    'frameColor': frameColor.toARGB32(),
    'textColor': textColor.toARGB32(),
    'accentTag': accentTag,
    'watermark': watermark,
    'customDesignPresetTheme': customDesignPresetTheme,
    'customDesignBytes': customDesignBytes != null
        ? base64Encode(customDesignBytes!)
        : null,
    'customAspectRatio': customAspectRatio,
    'designLayerMode': designLayerMode.name,
    'canvasRatio': canvasRatio,
    'customSlots': customSlots?.map((s) => s.toJson()).toList(),
    'showDateCaption': showDateCaption,
    'isCustom': isCustom,
  };

  factory PhotoLayoutModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String? ?? '';
    final rawBytes = json['customDesignBytes'] as String?;
    final rawSlots = json['customSlots'] as List<dynamic>?;
    final layerStr = json['designLayerMode'] as String?;
    final rawCustomFlag = json['isCustom'] as bool?;

    return PhotoLayoutModel(
      id: id,
      name: json['name'] as String? ?? 'Custom Layout',
      slots: (json['slots'] as num?)?.toInt() ?? 4,
      cols: (json['cols'] as num?)?.toInt() ?? 1,
      frameColor: Color((json['frameColor'] as num?)?.toInt() ?? 0xFF18181B),
      textColor: Color((json['textColor'] as num?)?.toInt() ?? 0xFFFFFFFF),
      accentTag: json['accentTag'] as String? ?? 'Imported Design',
      watermark: json['watermark'] as String? ?? '',
      customDesignPresetTheme: json['customDesignPresetTheme'] as String?,
      customDesignBytes: rawBytes != null && rawBytes.isNotEmpty
          ? base64Decode(rawBytes)
          : null,
      customAspectRatio: (json['customAspectRatio'] as num?)?.toDouble(),
      designLayerMode: layerStr == DesignLayerMode.overlay.name
          ? DesignLayerMode.overlay
          : DesignLayerMode.background,
      canvasRatio: json['canvasRatio'] as String? ?? '2:3',
      customSlots: rawSlots
          ?.whereType<Map<dynamic, dynamic>>()
          .map((e) => CustomSlotBox.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      showDateCaption: json['showDateCaption'] as bool? ?? false,
      isCustom: rawCustomFlag ?? id.startsWith('custom-'),
    );
  }
}
