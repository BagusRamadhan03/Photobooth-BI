import 'package:flutter/material.dart';

/// Representasi 1 Jepretan Pose (Simulasi Karakter Studio / Hasil Kamera)
class CapturedShotData {
  final int poseIndex;
  final String label;
  final DateTime capturedAt;

  const CapturedShotData({
    required this.poseIndex,
    required this.label,
    required this.capturedAt,
  });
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

  const PhotoHistoryItem({
    required this.id,
    required this.title,
    required this.timestamp,
    required this.layoutId,
    required this.filterId,
    required this.customFrameColor,
    required this.sticker,
    required this.photos,
  });

  PhotoHistoryItem copyWith({
    String? title,
    String? timestamp,
    String? layoutId,
    String? filterId,
    Color? customFrameColor,
    String? sticker,
    List<CapturedShotData>? photos,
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
    );
  }
}