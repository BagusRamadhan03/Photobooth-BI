import 'package:flutter/material.dart';

import '../Models/layout_model.dart';

/// Koleksi frame bawaan dengan nuansa Soft Pastel K-Booth.
class FramePresets {
  FramePresets._();

  static List<CustomSlotBox> _verticalSlots(int count) {
    const top = 4.0;
    const bottom = 9.0;
    const gap = 3.0;
    final height = (100.0 - top - bottom - gap * (count - 1)) / count;
    return List.generate(
      count,
      (i) => CustomSlotBox(
        id: 'slot-${i + 1}',
        x: 8,
        y: top + i * (height + gap),
        w: 84,
        h: height,
        radius: 10,
      ),
    );
  }

  static List<CustomSlotBox> _gridSlots(int count, int cols) {
    const padX = 7.0;
    const top = 6.0;
    const gap = 4.0;
    const bottom = 8.0;
    final rows = (count / cols).ceil();
    final w = (100 - padX * 2 - gap * (cols - 1)) / cols;
    final h = (100 - top - bottom - gap * (rows - 1)) / rows;
    return List.generate(count, (i) {
      final c = i % cols;
      final r = i ~/ cols;
      return CustomSlotBox(
        id: 'slot-${i + 1}',
        x: padX + c * (w + gap),
        y: top + r * (h + gap),
        w: w,
        h: h,
        radius: 12,
      );
    });
  }

  static List<CustomSlotBox> _filmSlots() {
    const top = 6.0;
    const gap = 3.5;
    const height = 18.0;
    return List.generate(
      4,
      (i) => CustomSlotBox(
        id: 'film-${i + 1}',
        x: 15,
        y: top + i * (height + gap),
        w: 70,
        h: height,
        radius: 2,
      ),
    );
  }

  static List<PhotoLayoutModel> defaults() {
    return [
      PhotoLayoutModel(
        id: 'strip-4',
        name: 'Classic 4-Strip',
        showDateCaption: true,
        slots: 4,
        cols: 1,
        frameColor: const Color(0xFF1F1A26),
        textColor: Colors.white,
        accentTag: 'Best Seller',
        watermark: 'BAROEDAK PHOTOBOOTH • LIFE4CUTS',
        canvasRatio: '1:2',
        customSlots: _verticalSlots(4),
      ),
      PhotoLayoutModel(
        id: 'strip-2',
        name: 'Duo Frame',
        slots: 2,
        cols: 1,
        frameColor: const Color(0xFFFFFBEB),
        textColor: const Color(0xFF92400E),
        accentTag: 'Couple',
        watermark: 'TWO OF US • BAROEDAK',
        canvasRatio: '1:2',
        showDateCaption: true,
        customSlots: _verticalSlots(2),
      ),
      PhotoLayoutModel(
        id: 'cloud-strip',
        name: 'Cloud Pastel',
        slots: 4,
        cols: 1,
        frameColor: const Color(0xFFFFF1F2),
        textColor: const Color(0xFF9F1239),
        accentTag: 'Pastel',
        watermark: 'SOFT CLOUD • BAROEDAK',
        customDesignPresetTheme: 'cloud-strip',
        canvasRatio: '1:2',
        customSlots: _verticalSlots(4),
      ),
      PhotoLayoutModel(
        id: 'cherry-strip',
        name: 'Cherry Blossom',
        slots: 4,
        cols: 1,
        frameColor: const Color(0xFFFFFBEB),
        textColor: const Color(0xFFBE123C),
        accentTag: 'Cute',
        watermark: 'CHERRY DAY • BAROEDAK',
        customDesignPresetTheme: 'cherry',
        canvasRatio: '1:2',
        customSlots: _verticalSlots(4),
      ),
      PhotoLayoutModel(
        id: 'grid-2x2',
        name: 'Pastel Checker',
        slots: 4,
        cols: 2,
        frameColor: const Color(0xFFFFF7ED),
        textColor: const Color(0xFF9A3412),
        accentTag: 'Couple',
        watermark: 'SWEET MOMENTS • BAROEDAK',
        customDesignPresetTheme: 'checker',
        canvasRatio: '2:3',
        customSlots: _gridSlots(4, 2),
      ),
      PhotoLayoutModel(
        id: 'hero-3',
        name: 'Hero Spotlight',
        slots: 3,
        cols: 1,
        frameColor: const Color(0xFFFDF2F8),
        textColor: const Color(0xFF831843),
        accentTag: '1 Besar + 2 Kecil',
        watermark: 'MAIN CHARACTER • BAROEDAK',
        canvasRatio: '2:3',
        showDateCaption: true,
        customSlots: const [
          CustomSlotBox(id: 'hero-1', x: 8, y: 6, w: 84, h: 47, radius: 12),
          CustomSlotBox(id: 'hero-2', x: 8, y: 56, w: 40, h: 27, radius: 10),
          CustomSlotBox(id: 'hero-3', x: 52, y: 56, w: 40, h: 27, radius: 10),
        ],
      ),
      PhotoLayoutModel(
        id: 'heart-grid',
        name: 'Heart Cut',
        slots: 4,
        cols: 2,
        frameColor: const Color(0xFFFDF2F8),
        textColor: const Color(0xFFBE185D),
        accentTag: 'Love',
        watermark: 'LOVE EDITION • BAROEDAK',
        customDesignPresetTheme: 'heart',
        canvasRatio: '2:3',
        customSlots: _gridSlots(4, 2),
      ),
      PhotoLayoutModel(
        id: 'film-35',
        name: 'Film 35mm',
        slots: 4,
        cols: 1,
        frameColor: const Color(0xFF18181B),
        textColor: const Color(0xFFFDE68A),
        accentTag: 'Retro',
        watermark: 'FILM 400 • BAROEDAK',
        customDesignPresetTheme: 'film-35',
        canvasRatio: '1:2',
        customSlots: _filmSlots(),
      ),
      PhotoLayoutModel(
        id: 'polaroid-1',
        name: 'Soft Polaroid',
        slots: 1,
        cols: 1,
        frameColor: Colors.white,
        textColor: const Color(0xFF4C1D95),
        accentTag: 'Minimalis',
        watermark: 'CAPTURED TODAY',
        canvasRatio: '4:5',
        showDateCaption: true,
        customSlots: const [
          CustomSlotBox(id: 'p1', x: 8, y: 7, w: 84, h: 68, radius: 6),
        ],
      ),
      PhotoLayoutModel(
        id: 'postcard-landscape',
        name: 'Postcard Landscape',
        slots: 1,
        cols: 1,
        frameColor: const Color(0xFFFFF7ED),
        textColor: const Color(0xFF7C2D12),
        accentTag: 'Landscape 3:2',
        watermark: 'WISH YOU WERE HERE • BAROEDAK',
        canvasRatio: '3:2',
        showDateCaption: true,
        customSlots: const [
          CustomSlotBox(id: 'postcard-1', x: 6, y: 6, w: 88, h: 78, radius: 8),
        ],
      ),
      PhotoLayoutModel(
        id: 'ticket-3',
        name: 'Ribbon Ticket',
        slots: 3,
        cols: 1,
        frameColor: const Color(0xFFFFFBEB),
        textColor: const Color(0xFF92400E),
        accentTag: 'Unique',
        watermark: 'ADMIT ONE • BAROEDAK',
        customDesignPresetTheme: 'ticket',
        canvasRatio: '2:3',
        customSlots: const [
          CustomSlotBox(id: 't1', x: 10, y: 10, w: 80, h: 22, radius: 4),
          CustomSlotBox(id: 't2', x: 10, y: 36, w: 80, h: 22, radius: 4),
          CustomSlotBox(id: 't3', x: 10, y: 62, w: 80, h: 22, radius: 4),
        ],
      ),
      PhotoLayoutModel(
        id: 'magazine-1',
        name: 'Magazine Cover',
        slots: 1,
        cols: 1,
        frameColor: Colors.white,
        textColor: const Color(0xFF111827),
        accentTag: 'Editorial',
        watermark: 'THE BAROEDAK ISSUE • 2026',
        customDesignPresetTheme: 'magazine',
        canvasRatio: '2:3',
        customSlots: const [
          CustomSlotBox(id: 'm1', x: 8, y: 16, w: 84, h: 62, radius: 2),
        ],
      ),
      PhotoLayoutModel(
        id: 'scrapbook-3',
        name: 'Scrapbook Story',
        slots: 3,
        cols: 1,
        frameColor: const Color(0xFFFEFCE8),
        textColor: const Color(0xFF713F12),
        accentTag: 'Aesthetic',
        watermark: 'DREAMY STUDIO • BAROEDAK',
        customDesignPresetTheme: 'scrapbook',
        canvasRatio: '2:3',
        customSlots: const [
          CustomSlotBox(
            id: 's1',
            x: 8,
            y: 8,
            w: 84,
            h: 23,
            radius: 8,
            rotation: -1.2,
          ),
          CustomSlotBox(
            id: 's2',
            x: 8,
            y: 36,
            w: 84,
            h: 23,
            radius: 8,
            rotation: 1.1,
          ),
          CustomSlotBox(
            id: 's3',
            x: 8,
            y: 64,
            w: 84,
            h: 23,
            radius: 8,
            rotation: -0.8,
          ),
        ],
      ),
      PhotoLayoutModel(
        id: 'y2k-chrome',
        name: 'Y2K Chrome',
        slots: 4,
        cols: 1,
        frameColor: const Color(0xFFE0E7FF),
        textColor: const Color(0xFF312E81),
        accentTag: 'Futuristik',
        watermark: 'Y2K STAR • BAROEDAK',
        customDesignPresetTheme: 'y2k-chrome',
        canvasRatio: '1:2',
        customSlots: _verticalSlots(4),
      ),
      PhotoLayoutModel(
        id: 'strip-3',
        name: 'Pastel 3-Cut',
        slots: 3,
        cols: 1,
        frameColor: const Color(0xFFEDE9FE),
        textColor: const Color(0xFF4C1D95),
        accentTag: 'Aesthetic',
        watermark: 'DREAMY STUDIO BOOTH',
        canvasRatio: '1:2',
        showDateCaption: true,
        customSlots: _verticalSlots(3),
      ),
    ];
  }
}
