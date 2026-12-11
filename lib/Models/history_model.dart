import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'camera_mode.dart';

/// Representasi 1 Jepretan Pose (Simulasi Karakter Studio / Hasil Kamera)
class CapturedShotData {
  final int poseIndex;
  final String label;
  final DateTime capturedAt;
  final Uint8List? imageBytes; // Hasil jepretan kamera asli (null = simulasi)

  const CapturedShotData({
    required this.poseIndex,
    required this.label,
    required this.capturedAt,
    this.imageBytes,
  });

  Map<String, dynamic> toJson() => {
    'poseIndex': poseIndex,
    'label': label,
    'capturedAt': capturedAt.toIso8601String(),
    'imageBytes': imageBytes != null ? base64Encode(imageBytes!) : null,
  };

  factory CapturedShotData.fromJson(Map<String, dynamic> json) {
    final rawBytes = json['imageBytes'] as String?;
    return CapturedShotData(
      poseIndex: (json['poseIndex'] as num?)?.toInt() ?? 0,
      label: json['label'] as String? ?? 'SHOT',
      capturedAt:
          DateTime.tryParse(json['capturedAt'] as String? ?? '') ??
          DateTime.now(),
      imageBytes: rawBytes != null && rawBytes.isNotEmpty
          ? base64Decode(rawBytes)
          : null,
    );
  }
}

/// Model Item Riwayat Foto (History) yang Bisa Diedit Ulang
class PhotoHistoryItem {
  final String id;
  final String title;
  final String timestamp;
  final String layoutId;
  final String filterId;
  final Color customFrameColor;
  final String sticker;
  final List<CapturedShotData> photos;
  final int initialDurationSec;
  final CameraMode cameraMode;
  final String? backgroundId;

  const PhotoHistoryItem({
    required this.id,
    required this.title,
    required this.timestamp,
    required this.layoutId,
    required this.filterId,
    required this.customFrameColor,
    required this.sticker,
    required this.photos,
    required this.initialDurationSec,
    this.cameraMode = CameraMode.withoutBackground,
    this.backgroundId,
  });

  PhotoHistoryItem copyWith({
    String? title,
    String? timestamp,
    String? layoutId,
    String? filterId,
    Color? customFrameColor,
    String? sticker,
    List<CapturedShotData>? photos,
    int? initialDurationSec,
    CameraMode? cameraMode,
    String? backgroundId,
  }) {
    return PhotoHistoryItem(
      id: id,
      title: title ?? this.title,
      timestamp: timestamp ?? this.timestamp,
      layoutId: layoutId ?? this.layoutId,
      filterId: filterId ?? this.filterId,
      customFrameColor: customFrameColor ?? this.customFrameColor,
      sticker: sticker ?? this.sticker,
      photos: photos ?? this.photos,
      initialDurationSec: initialDurationSec ?? this.initialDurationSec,
      cameraMode: cameraMode ?? this.cameraMode,
      backgroundId: backgroundId ?? this.backgroundId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'timestamp': timestamp,
    'layoutId': layoutId,
    'filterId': filterId,
    'customFrameColor': customFrameColor.toARGB32(),
    'sticker': sticker,
    'photos': photos.map((p) => p.toJson()).toList(),
    'initialDurationSec': initialDurationSec,
    'cameraMode': cameraMode.storageValue,
    'backgroundId': backgroundId,
  };

  factory PhotoHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photos'] as List<dynamic>? ?? const [];
    return PhotoHistoryItem(
      id:
          json['id'] as String? ??
          'hist-${DateTime.now().millisecondsSinceEpoch}',
      title: json['title'] as String? ?? 'Sesi Foto',
      timestamp: json['timestamp'] as String? ?? '',
      layoutId: json['layoutId'] as String? ?? 'strip-4',
      filterId: json['filterId'] as String? ?? 'normal',
      customFrameColor: Color(
        (json['customFrameColor'] as num?)?.toInt() ?? 0xFF18181B,
      ),
      sticker: json['sticker'] as String? ?? '✨',
      initialDurationSec: (json['initialDurationSec'] as num?)?.toInt() ?? 600,
      photos: rawPhotos
          .map(
            (p) => CapturedShotData.fromJson(
              Map<String, dynamic>.from(p as Map<dynamic, dynamic>),
            ),
          )
          .toList(),
      cameraMode: CameraMode.fromStorage(json['cameraMode'] as String?),
      backgroundId: json['backgroundId'] as String?,
    );
  }
}
