import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:bussines_intelligence/Models/filter_model.dart';
import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/Models/history_model.dart';

import 'ui_kit.dart';

/// Hasil export PNG. Di web file langsung terunduh, sehingga [completed]
/// bernilai true walau file picker mengembalikan null.
class StripExportResult {
  final bool completed;
  final bool isWebDownload;

  const StripExportResult({
    required this.completed,
    required this.isWebDownload,
  });
}

/// Komponen View untuk merender Cetakan Strip Foto beserta Custom Design & Slot Bebas
class PhotoStripRenderer extends StatelessWidget {
  /// Helper untuk merender widget di dalam [RepaintBoundary] menjadi PNG dan menyimpannya ke folder perangkat
  static Future<StripExportResult> captureAndSaveStripToFolder({
    required GlobalKey boundaryKey,
    required String baseFileName,
    double pixelRatio = 4.0,
  }) async {
    final context = boundaryKey.currentContext;
    if (context == null) {
      throw Exception('Cetakan belum siap dirender.');
    }
    final boundary = context.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      throw Exception('Render boundary tidak ditemukan.');
    }

    final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
    final ByteData? byteData = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (byteData == null) {
      throw Exception('Gagal mengonversi gambar ke format PNG.');
    }
    final Uint8List pngBytes = byteData.buffer.asUint8List();

    final sanitized = baseFileName
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    final fileName =
        '${sanitized.isEmpty ? 'Baroedak_Strip' : sanitized}_${DateTime.now().millisecondsSinceEpoch}.png';

    final saved = await FilePicker.saveFile(
      dialogTitle: 'Simpan Cetakan Foto ke Folder',
      fileName: fileName,
      bytes: pngBytes,
      mimeType: 'image/png',
    );

    return StripExportResult(
      completed: saved != null || kIsWeb,
      isWebDownload: kIsWeb,
    );
  }

  final PhotoLayoutModel layout;
  final PhotoFilterPreset filter;
  final List<double>? customColorMatrix;
  final List<CapturedShotData> photos;
  final Color? frameColorOverride;
  final String stickerSymbol;
  final bool compact;
  final bool grainEnabled;
  final bool vignetteEnabled;
  final bool lightLeakEnabled;
  final bool timestampEnabled;
  final ValueChanged<int>? onSlotTap;

  const PhotoStripRenderer({
    super.key,
    required this.layout,
    required this.filter,
    this.customColorMatrix,
    required this.photos,
    this.frameColorOverride,
    this.stickerSymbol = '',
    this.compact = false,
    this.grainEnabled = false,
    this.vignetteEnabled = false,
    this.lightLeakEnabled = false,
    this.timestampEnabled = false,
    this.onSlotTap,
  });

  String _stampFor(CapturedShotData shot) {
    final d = shot.capturedAt;
    final month = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}.$month.$day';
  }

  String _dateCaption() {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final date = photos.isNotEmpty ? photos.first.capturedAt : DateTime.now();
    return '${date.day.toString().padLeft(2, '0')} '
        '${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final bool hasUploadedFile = layout.customDesignBytes != null;
    final bgColor = hasUploadedFile
        ? Colors.transparent
        : (frameColorOverride ?? layout.frameColor);
    final txtColor = layout.textColor;
    final matrix = customColorMatrix ?? filter.buildColorMatrix();
    final slots =
        layout.customSlots ?? _buildFallbackSlots(layout.slots, layout.cols);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: compact ? 180 : 300),
        child: AspectRatio(
          aspectRatio: layout.aspectRatioValue,
          child: Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: hasUploadedFile
                  ? BorderRadius.zero
                  : BorderRadius.circular(compact ? 14 : 20),
              border: hasUploadedFile
                  ? null
                  : Border.all(color: Colors.white.withValues(alpha: 0.18)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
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
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onSlotTap != null && shot != null
                              ? () => onSlotTap!(idx)
                              : null,
                          child: Transform.rotate(
                            angle: slot.rotation * (math.pi / 180.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: shot != null
                                    ? Colors.transparent
                                    : const Color(0xFF0F172A)
                                          .withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(
                                  compact ? slot.radius * 0.6 : slot.radius,
                                ),
                                border: hasUploadedFile
                                    ? null
                                    : Border.all(
                                        color: Colors.black.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: shot != null
                                  ? Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ColorFiltered(
                                          colorFilter: ColorFilter.matrix(
                                            matrix,
                                          ),
                                          child: shot.imageBytes != null
                                              ? Image.memory(
                                                  shot.imageBytes!,
                                                  fit: BoxFit.cover,
                                                  gaplessPlayback: true,
                                                  cacheWidth: compact
                                                      ? 420
                                                      : 1680,
                                                  filterQuality:
                                                      FilterQuality.medium,
                                                )
                                              : SimulatedStudioPoseArtwork(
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
                                        if (timestampEnabled)
                                          Positioned(
                                            left: compact ? 3 : 6,
                                            bottom: compact ? 2 : 4,
                                            child: Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: compact ? 3 : 5,
                                                vertical: 1,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(
                                                  alpha: 0.45,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                _stampFor(shot),
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: compact ? 5 : 7.5,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.4,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    )
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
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

                    // 4. TANGGAL FOTO UNTUK LAYOUT POLAROID / POSTCARD
                    if (layout.showDateCaption)
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: layout.watermark.isNotEmpty && !hasUploadedFile
                            ? (compact ? 11 : 19)
                            : (compact ? 5 : 8),
                        child: IgnorePointer(
                          child: Text(
                            _dateCaption(),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: txtColor.withValues(alpha: 0.9),
                              fontSize: compact ? 7 : 9.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),

                    // 5. WATERMARK FOOTER (Hanya tampil jika bukan desain file upload atau jika diisi manual)
                    if (layout.watermark.isNotEmpty && !hasUploadedFile)
                      Positioned(
                        left: 6,
                        right: 6,
                        bottom: compact ? 2 : 5,
                        child: IgnorePointer(
                          child: Text(
                            layout.watermark,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: txtColor,
                              fontSize: compact ? 6.5 : 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                              shadows: const [
                                Shadow(color: Colors.black54, blurRadius: 4),
                              ],
                            ),
                          ),
                        ),
                      ),
                    PhotoFinishOverlay(
                      grain: grainEnabled,
                      vignette: vignetteEnabled,
                      lightLeak: lightLeakEnabled,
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
      return Image.memory(layout.customDesignBytes!, fit: BoxFit.fill);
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
    switch (theme) {
      case 'cloud-strip':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFFF1F2), Color(0xFFEDE9FE), Color(0xFFE0F2FE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -16,
                left: -20,
                child: Icon(
                  Icons.cloud_rounded,
                  size: compact ? 48 : 84,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              Positioned(
                top: 26,
                right: -16,
                child: Icon(
                  Icons.cloud_rounded,
                  size: compact ? 34 : 60,
                  color: Colors.white.withValues(alpha: 0.55),
                ),
              ),
              Positioned(
                bottom: -22,
                right: -10,
                child: Icon(
                  Icons.cloud_rounded,
                  size: compact ? 56 : 96,
                  color: Colors.white.withValues(alpha: 0.65),
                ),
              ),
              _frameLabel('SOFT CLOUD', const Color(0xFF9F1239)),
            ],
          ),
        );
      case 'cherry':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFFFBEB), Color(0xFFFFF1F2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              for (final pos in const [
                [-12.0, 8.0, 34.0],
                [78.0, 34.0, 26.0],
                [6.0, 62.0, 22.0],
                [70.0, 74.0, 30.0],
              ])
                Positioned(
                  left: pos[0],
                  top: pos[1],
                  child: Icon(
                    Icons.local_florist_rounded,
                    size: compact ? pos[2] * 0.55 : pos[2],
                    color: const Color(0xFFFDA4AF).withValues(alpha: 0.75),
                  ),
                ),
              _frameLabel('CHERRY BLOSSOM', const Color(0xFFBE123C)),
            ],
          ),
        );
      case 'checker':
        return CustomPaint(
          painter: _CheckerPainter(
            colorA: const Color(0xFFFCE7F3),
            colorB: const Color(0xFFFFFBEB),
            colorC: const Color(0xFFEDE9FE),
          ),
          child: Stack(
            children: [_frameLabel('PASTEL CHECKER', const Color(0xFF9A3412))],
          ),
        );
      case 'heart':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFDF2F8), Color(0xFFFCE7F3), Color(0xFFF5F3FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 4,
                left: 8,
                child: Icon(
                  Icons.favorite_rounded,
                  size: compact ? 14 : 22,
                  color: const Color(0xFFFB7185).withValues(alpha: 0.45),
                ),
              ),
              Positioned(
                top: 18,
                right: 10,
                child: Icon(
                  Icons.favorite_rounded,
                  size: compact ? 9 : 15,
                  color: const Color(0xFFA78BFA).withValues(alpha: 0.5),
                ),
              ),
              Positioned(
                bottom: 18,
                left: 12,
                child: Icon(
                  Icons.favorite_rounded,
                  size: compact ? 8 : 13,
                  color: const Color(0xFFFB7185).withValues(alpha: 0.35),
                ),
              ),
              _frameLabel('LOVE EDITION', const Color(0xFFBE185D)),
            ],
          ),
        );
      case 'film-35':
        return Container(
          color: const Color(0xFF18181B),
          child: Stack(
            children: [
              const Positioned(
                left: 3,
                top: 0,
                bottom: 0,
                child: _SprocketStrip(),
              ),
              const Positioned(
                right: 3,
                top: 0,
                bottom: 0,
                child: _SprocketStrip(),
              ),
              _frameLabel('FILM 400', const Color(0xFFFDE68A), top: 4),
            ],
          ),
        );
      case 'magazine':
        return Container(
          color: Colors.white,
          child: Stack(
            children: [
              Positioned(
                top: compact ? 3 : 6,
                left: 6,
                right: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BAROEDAK',
                      style: TextStyle(
                        color: const Color(0xFF111827),
                        fontSize: compact ? 11 : 19,
                        height: 0.95,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'THE SOFT ISSUE',
                      style: TextStyle(
                        color: const Color(0xFFFB7185),
                        fontSize: compact ? 4 : 6.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 8,
                bottom: compact ? 10 : 17,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(8, (i) {
                    return Container(
                      width: compact ? 1 : 1.5,
                      height: compact ? 6 : 10,
                      margin: const EdgeInsets.only(right: 1.5),
                      color: i.isEven
                          ? const Color(0xFF111827)
                          : const Color(0xFF9CA3AF),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      case 'ticket':
        return CustomPaint(
          painter: _DashedBorderPainter(color: const Color(0xFFD97706)),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 3,
                  left: 0,
                  right: 0,
                  child: Text(
                    'ADMIT ONE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF92400E),
                      fontSize: compact ? 4.5 : 7,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                Positioned(
                  left: -6,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Container(
                      width: compact ? 8 : 12,
                      height: compact ? 8 : 12,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: -6,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Container(
                      width: compact ? 8 : 12,
                      height: compact ? 8 : 12,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case 'scrapbook':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFEFCE8), Color(0xFFFFF1F2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: compact ? 2 : 4,
                left: compact ? -8 : -12,
                child: Transform.rotate(
                  angle: -0.18,
                  child: Container(
                    width: compact ? 46 : 72,
                    height: compact ? 9 : 14,
                    color: const Color(0xFFFDE68A).withValues(alpha: 0.7),
                  ),
                ),
              ),
              Positioned(
                top: compact ? 2 : 4,
                right: compact ? -6 : -10,
                child: Transform.rotate(
                  angle: 0.16,
                  child: Container(
                    width: compact ? 40 : 62,
                    height: compact ? 9 : 14,
                    color: const Color(0xFFFBCFE8).withValues(alpha: 0.7),
                  ),
                ),
              ),
              Positioned(
                bottom: compact ? 8 : 14,
                left: compact ? -6 : -10,
                child: Transform.rotate(
                  angle: 0.12,
                  child: Container(
                    width: compact ? 36 : 56,
                    height: compact ? 8 : 12,
                    color: const Color(0xFFA7F3D0).withValues(alpha: 0.6),
                  ),
                ),
              ),
              _frameLabel('SCRAPBOOK STORY', const Color(0xFF713F12)),
            ],
          ),
        );
      case 'y2k-chrome':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFF8FAFC), Color(0xFFE0E7FF), Color(0xFFFCE7F3)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 4,
                left: 6,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: compact ? 12 : 18,
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.55),
                ),
              ),
              Positioned(
                top: 16,
                right: 6,
                child: Icon(
                  Icons.star_rounded,
                  size: compact ? 8 : 13,
                  color: const Color(0xFFFB7185).withValues(alpha: 0.6),
                ),
              ),
              Positioned(
                bottom: 16,
                left: 10,
                child: Icon(
                  Icons.star_rounded,
                  size: compact ? 7 : 11,
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.35),
                ),
              ),
              _frameLabel('Y2K STAR', const Color(0xFF312E81)),
            ],
          ),
        );
      case 'floral-lace':
        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFFFFF1F2),
            border: Border.all(
              color: const Color(0xFFF9A8D4),
              width: compact ? 2 : 4,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 2,
                left: 4,
                child: Icon(
                  Icons.local_florist_rounded,
                  size: compact ? 11 : 17,
                  color: const Color(0xFFF472B6).withValues(alpha: 0.6),
                ),
              ),
              Positioned(
                bottom: 12,
                right: 5,
                child: Icon(
                  Icons.local_florist_rounded,
                  size: compact ? 9 : 14,
                  color: const Color(0xFFA78BFA).withValues(alpha: 0.55),
                ),
              ),
              _frameLabel('SOFT BOTANICAL', const Color(0xFF9F1239)),
            ],
          ),
        );
      case 'arcade-overlay':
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
                    'RETRO ARCADE OVERLAY',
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
      default:
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFFBCFE8), Color(0xFFC4B5FD), Color(0xFF99F6E4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(children: [_frameLabel('Y2K STUDIO', Colors.white)]),
        );
    }
  }

  Widget _frameLabel(String text, Color color, {double top = 5}) {
    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: compact ? 6.5 : 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

class _SprocketStrip extends StatelessWidget {
  const _SprocketStrip();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(
        12,
        (index) => Container(
          width: 5,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(1.5),
          ),
        ),
      ),
    );
  }
}

class _CheckerPainter extends CustomPainter {
  final Color colorA;
  final Color colorB;
  final Color colorC;

  const _CheckerPainter({
    required this.colorA,
    required this.colorB,
    required this.colorC,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 16.0;
    final paint = Paint();
    final cols = (size.width / cell).ceil();
    final rows = (size.height / cell).ceil();
    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        final palette = [colorA, colorB, colorC];
        paint.color = palette[(x + y) % palette.length];
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell, cell), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerPainter oldDelegate) => false;
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;

  const _DashedBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const dash = 5.0;
    const gap = 4.0;
    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color;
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
                color: Colors.white.withValues(alpha: 0.14),
              ),
            ),
          ),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: compact ? 28 : 68,
                    height: compact ? 28 : 68,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFED7AA),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.6),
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
                        color: Colors.black.withValues(alpha: 0.45),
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
            ),
          ),
        ],
      ),
    );
  }
}
