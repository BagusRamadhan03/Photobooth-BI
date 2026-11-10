import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../models/filter_model.dart';
import '../../models/layout_model.dart';
import '../../models/history_model.dart';

/// Komponen View untuk merender Cetakan Strip Foto beserta Custom Design & Slot Bebas
class PhotoStripRenderer extends StatelessWidget {
  final PhotoLayoutModel layout;
  final PhotoFilterPreset filter;
  final List<double>? customColorMatrix;
  final List<CapturedShotData> photos;
  final Color? frameColorOverride;
  final String stickerSymbol;
  final bool compact;

  const PhotoStripRenderer({
    super.key,
    required this.layout,
    required this.filter,
    this.customColorMatrix,
    required this.photos,
    this.frameColorOverride,
    this.stickerSymbol = '✨',
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = frameColorOverride ?? layout.frameColor;
    final txtColor = layout.textColor;
    final matrix = customColorMatrix ?? filter.buildColorMatrix();
    final slots =
        layout.customSlots ?? _buildFallbackSlots(layout.slots, layout.cols);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: compact ? 180 : 300,
        ),
        child: AspectRatio(
          aspectRatio: layout.aspectRatioValue,
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(compact ? 14 : 20),
              border: Border.all(color: Colors.white.withOpacity(0.18)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.45),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final canvasW = constraints.maxWidth;
                final canvasH = constraints.maxHeight;

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // 1. LAYER BACKGROUND DESIGN
                    if (layout.hasCustomDesign &&
                        layout.designLayerMode == DesignLayerMode.background)
                      _buildCustomDesignArtwork(layout, compact),

                    // 2. LAYER KOTAK SLOT FOTO SESUAI KOORDINAT PERSENTASE
                    ...List.generate(slots.length, (idx) {
                      final slot = slots[idx];
                      final shot = idx < photos.length ? photos[idx] : null;

                      final left = (slot.x / 100.0) * canvasW;
                      final top = (slot.y / 100.0) * canvasH;
                      final width = (slot.w / 100.0) * canvasW;
                      final height = (slot.h / 100.0) * canvasH;

                      return Positioned(
                        left: left,
                        top: top,
                        width: width,
                        height: height,
                        child: Transform.rotate(
                          angle: slot.rotation * (math.pi / 180.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A).withOpacity(0.85),
                              borderRadius: BorderRadius.circular(
                                compact ? slot.radius * 0.6 : slot.radius,
                              ),
                              border: Border.all(
                                color: Colors.black.withOpacity(0.2),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: shot != null
                                ? Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ColorFiltered(
                                        colorFilter: ColorFilter.matrix(matrix),
                                        child: SimulatedStudioPoseArtwork(
                                          poseIndex: shot.poseIndex,
                                          label: shot.label,
                                          compact: compact,
                                        ),
                                      ),
                                      if (filter.overlayTint !=
                                          Colors.transparent)
                                        Container(color: filter.overlayTint),
                                      if (stickerSymbol.isNotEmpty)
                                        Positioned(
                                          right: compact ? 3 : 6,
                                          bottom: compact ? 2 : 4,
                                          child: Text(
                                            stickerSymbol,
                                            style: TextStyle(
                                              fontSize: compact ? 10 : 14,
                                            ),
                                          ),
                                        ),
                                    ],
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.camera_alt_outlined,
                                        size: compact ? 13 : 18,
                                        color: Colors.white54,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '#${idx + 1}',
                                        style: TextStyle(
                                          fontSize: compact ? 8 : 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white54,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      );
                    }),

                    // 3. LAYER FOREGROUND OVERLAY DESIGN (PNG OVERLAY)
                    if (layout.hasCustomDesign &&
                        layout.designLayerMode == DesignLayerMode.overlay)
                      IgnorePointer(
                        child: _buildCustomDesignArtwork(layout, compact),
                      ),

                    // 4. WATERMARK FOOTER
                    if (layout.watermark.isNotEmpty)
                      Positioned(
                        left: 6,
                        right: 6,
                        bottom: compact ? 4 : 8,
                        child: IgnorePointer(
                          child: Text(
                            '$stickerSymbol ${layout.watermark}',
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: txtColor,
                              fontSize: compact ? 7.5 : 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                              shadows: const [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<CustomSlotBox> _buildFallbackSlots(int count, int cols) {
    final int rows = (count / cols).ceil();
    final double slotW = (84.0 / cols);
    final double slotH = (76.0 / rows);
    return List.generate(count, (idx) {
      final c = idx % cols;
      final r = idx ~/ cols;
      return CustomSlotBox(
        id: 'fb-$idx',
        x: 6.0 + c * (slotW + 4.0),
        y: 6.0 + r * (slotH + 4.0),
        w: slotW,
        h: slotH,
      );
    });
  }

  Widget _buildCustomDesignArtwork(PhotoLayoutModel layout, bool compact) {
    if (layout.customDesignBytes != null) {
      return Image.memory(
        layout.customDesignBytes!,
        fit: BoxFit.cover,
      );
    }
    if (layout.customDesignImageUrl != null &&
        layout.customDesignImageUrl!.isNotEmpty) {
      return Image.network(
        layout.customDesignImageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _PresetFrameDesignPainterWidget(
          theme: layout.customDesignPresetTheme ?? 'y2k-cyber',
          compact: compact,
        ),
      );
    }
    return _PresetFrameDesignPainterWidget(
      theme: layout.customDesignPresetTheme ?? 'y2k-cyber',
      compact: compact,
    );
  }
}

class _PresetFrameDesignPainterWidget extends StatelessWidget {
  final String theme;
  final bool compact;

  const _PresetFrameDesignPainterWidget({
    required this.theme,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (theme == 'floral-lace') {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F2),
          border: Border.all(
            color: const Color(0xFFF43F5E),
            width: compact ? 2 : 4,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 6,
              left: 0,
              right: 0,
              child: Text(
                '✿ Soft Botanical Frame ✿',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF9F1239),
                  fontSize: compact ? 7 : 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (theme == 'arcade-overlay') {
      return Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFF38BDF8),
            width: compact ? 3 : 6,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: 4,
              left: 0,
              right: 0,
              child: Container(
                color: const Color(0xCC0F172A),
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '⚡ RETRO ARCADE OVERLAY ⚡',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF38BDF8),
                    fontSize: compact ? 6.5 : 10,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF06B6D4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: 5,
            left: 0,
            right: 0,
            child: Text(
              '★ Y2K STUDIO EDITION ★',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 6.5 : 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Komponen View Ilustrasi Karakter Pose Studio Interaktif
class SimulatedStudioPoseArtwork extends StatelessWidget {
  final int poseIndex;
  final String label;
  final bool compact;

  const SimulatedStudioPoseArtwork({
    super.key,
    required this.poseIndex,
    required this.label,
    this.compact = false,
  });

  static const List<List<Color>> _bgGradients = [
    [Color(0xFFF43F5E), Color(0xFF8B5CF6)],
    [Color(0xFFEC4899), Color(0xFFF97316)],
    [Color(0xFF3B82F6), Color(0xFF14B8A6)],
    [Color(0xFF8B5CF6), Color(0xFF06B6D4)],
    [Color(0xFF10B981), Color(0xFF3B82F6)],
    [Color(0xFFF59E0B), Color(0xFFEF4444)],
  ];

  @override
  Widget build(BuildContext context) {
    final pair = _bgGradients[poseIndex % _bgGradients.length];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: pair,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -15,
            right: -15,
            child: Container(
              width: compact ? 40 : 90,
              height: compact ? 40 : 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.14),
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: compact ? 28 : 68,
                height: compact ? 28 : 68,
                decoration: BoxDecoration(
                  color: const Color(0xFFFED7AA),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withOpacity(0.6),
                    width: compact ? 1.5 : 3,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  poseIndex.isEven ? '😎' : '😄',
                  style: TextStyle(fontSize: compact ? 14 : 32),
                ),
              ),
              if (!compact) const SizedBox(height: 6),
              if (!compact)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}