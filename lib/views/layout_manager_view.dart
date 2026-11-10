import 'package:flutter/material.dart';
import '../main.dart';
import '../models/layout_model.dart';
import '../controllers/studio_controller.dart';
import 'components/photo_strip_renderer.dart';

class LayoutManagerView extends StatefulWidget {
  const LayoutManagerView({super.key});

  @override
  State<LayoutManagerView> createState() => _LayoutManagerViewState();
}

class _LayoutManagerViewState extends State<LayoutManagerView> {
  String? _editingLayoutId;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _watermarkCtrl =
      TextEditingController(text: 'CUSTOM EDITION • 2026');
  final TextEditingController _imageUrlCtrl = TextEditingController();

  Color _frameColor = const Color(0xFF18181B);
  Color _textColor = Colors.white;
  String? _presetDesignTheme = 'y2k-cyber';
  DesignLayerMode _layerMode = DesignLayerMode.background;
  String _canvasRatio = '2:3';

  late List<CustomSlotBox> _slotBoxes;
  int _activeSlotIdx = 0;

  @override
  void initState() {
    super.initState();
    _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 2);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _watermarkCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  double get _editorAspectRatio {
    switch (_canvasRatio) {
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

  void _loadExistingLayoutIntoEditor(PhotoLayoutModel item) {
    setState(() {
      _editingLayoutId = item.id;
      _nameCtrl.text = item.name;
      _watermarkCtrl.text = item.watermark;
      _frameColor = item.frameColor;
      _textColor = item.textColor;
      _presetDesignTheme = item.customDesignPresetTheme;
      _imageUrlCtrl.text = item.customDesignImageUrl ?? '';
      _layerMode = item.designLayerMode;
      _canvasRatio = item.canvasRatio;
      _slotBoxes = item.customSlots != null && item.customSlots!.isNotEmpty
          ? item.customSlots!.map((s) => s.copyWith()).toList()
          : StudioController.generateDefaultFreeformSlots(
              item.slots,
              item.cols,
            );
      _activeSlotIdx = 0;
    });
  }

  void _addSlotBox() {
    if (_slotBoxes.length >= 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maksimal 8 slot foto dalam 1 layout.')),
      );
      return;
    }
    setState(() {
      final idx = _slotBoxes.length;
      _slotBoxes.add(
        CustomSlotBox(
          id: 'slot-${DateTime.now().millisecondsSinceEpoch}',
          x: (10.0 + (idx % 2) * 42.0).clamp(0.0, 65.0),
          y: (10.0 + (idx ~/ 2) * 24.0).clamp(0.0, 65.0),
          w: 36,
          h: 22,
          radius: 8,
        ),
      );
      _activeSlotIdx = _slotBoxes.length - 1;
    });
  }

  void _removeActiveSlotBox() {
    if (_slotBoxes.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimal harus ada 1 slot foto.')),
      );
      return;
    }
    setState(() {
      _slotBoxes.removeAt(_activeSlotIdx);
      _activeSlotIdx = (_activeSlotIdx - 1).clamp(0, _slotBoxes.length - 1);
    });
  }

  void _updateActiveSlot({
    double? x,
    double? y,
    double? w,
    double? h,
    double? radius,
    double? rotation,
  }) {
    setState(() {
      final cur = _slotBoxes[_activeSlotIdx];
      final nextW = (w ?? cur.w).clamp(12.0, 95.0);
      final nextH = (h ?? cur.h).clamp(10.0, 92.0);
      final nextX = (x ?? cur.x).clamp(0.0, 100.0 - nextW);
      final nextY = (y ?? cur.y).clamp(0.0, 100.0 - nextH);

      _slotBoxes[_activeSlotIdx] = cur.copyWith(
        x: nextX,
        y: nextY,
        w: nextW,
        h: nextH,
        radius: radius ?? cur.radius,
        rotation: rotation ?? cur.rotation,
      );
    });
  }

  void _handleSaveLayout() {
    final controller = StudioControllerScope.of(context);
    controller.saveOrUpdateCustomLayout(
      existingId: _editingLayoutId,
      name: _nameCtrl.text,
      frameColor: _frameColor,
      textColor: _textColor,
      watermark: _watermarkCtrl.text,
      customDesignPresetTheme: _presetDesignTheme,
      customDesignImageUrl:
          _imageUrlCtrl.text.trim().isEmpty ? null : _imageUrlCtrl.text.trim(),
      designLayerMode: _layerMode,
      canvasRatio: _canvasRatio,
      customSlots: _slotBoxes,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _editingLayoutId != null
              ? 'Perubahan layout berhasil disimpan!'
              : 'Layout & Custom Design baru berhasil disimpan dan diaktifkan!',
        ),
      ),
    );
    setState(() {
      _editingLayoutId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final samplePhotos = controller.historyList.first.photos;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1220),
          child: Wrap(
            spacing: 20,
            runSpacing: 20,
            children: [
              // KIRI: KOLEKSI LAYOUT FOTO
              SizedBox(
                width: 440,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Koleksi Layout (${controller.layouts.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pilih layout untuk digunakan atau klik "Atur Posisi" untuk memodifikasi desain & posisi slotnya.',
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                      const SizedBox(height: 16),
                      ...controller.layouts.map((item) {
                        final isSelected =
                            controller.selectedLayoutId == item.id;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0x33D946EF)
                                : const Color(0xFF1F2937),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFD946EF)
                                  : Colors.white12,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 92,
                                child: PhotoStripRenderer(
                                  layout: item,
                                  filter: controller.activeFilter,
                                  photos: samplePhotos,
                                  compact: true,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 6,
                                      children: [
                                        Chip(
                                          label: Text(
                                            item.accentTag,
                                            style:
                                                const TextStyle(fontSize: 10),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                        ),
                                        Chip(
                                          label: Text(
                                            '${item.slots} Slot (${item.canvasRatio})',
                                            style:
                                                const TextStyle(fontSize: 10),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      item.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _loadExistingLayoutIntoEditor(
                                            item,
                                          ),
                                          icon: const Icon(
                                            Icons.open_with,
                                            size: 14,
                                          ),
                                          label: const Text(
                                            'Atur Posisi',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                        FilledButton.tonal(
                                          onPressed: () {
                                            controller.selectLayout(item.id);
                                            controller.setTabIndex(0);
                                          },
                                          child: const Text(
                                            'Pakai Foto ➔',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              // KANAN: STUDIO IMPORT DESIGN SENDIRI & INTERACTIVE SLOT EDITOR
              SizedBox(
                width: 730,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _editingLayoutId != null
                                      ? 'Edit Desain & Posisi Slot Layout'
                                      : 'Import Desain Sendiri & Interactive Slot Editor',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const Text(
                                  'Import desain frame buatanmu (preset/URL gambar PNG/JPG) lalu geser (drag) dan ubah ukuran kotak slot foto di kanvas.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_editingLayoutId != null)
                            OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _editingLayoutId = null;
                                  _nameCtrl.clear();
                                });
                              },
                              child: const Text('+ Buat Baru'),
                            ),
                        ],
                      ),
                      const Divider(height: 24),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F2937),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFD946EF).withOpacity(0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '1. Pilih / Import Desain Frame Sendiri:',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ChoiceChip(
                                  label: const Text('★ Y2K Cyber Strip'),
                                  selected: _presetDesignTheme == 'y2k-cyber',
                                  onSelected: (_) => setState(() {
                                    _presetDesignTheme = 'y2k-cyber';
                                    _layerMode = DesignLayerMode.background;
                                    _canvasRatio = '1:2';
                                    _slotBoxes = StudioController
                                        .generateDefaultFreeformSlots(4, 1);
                                    _activeSlotIdx = 0;
                                  }),
                                ),
                                ChoiceChip(
                                  label: const Text('✿ Botanical Floral 2x2'),
                                  selected: _presetDesignTheme == 'floral-lace',
                                  onSelected: (_) => setState(() {
                                    _presetDesignTheme = 'floral-lace';
                                    _layerMode = DesignLayerMode.background;
                                    _canvasRatio = '2:3';
                                    _slotBoxes = StudioController
                                        .generateDefaultFreeformSlots(4, 2);
                                    _activeSlotIdx = 0;
                                  }),
                                ),
                                ChoiceChip(
                                  label: const Text('⚡ Retro Arcade Overlay'),
                                  selected:
                                      _presetDesignTheme == 'arcade-overlay',
                                  onSelected: (_) => setState(() {
                                    _presetDesignTheme = 'arcade-overlay';
                                    _layerMode = DesignLayerMode.overlay;
                                    _canvasRatio = '2:3';
                                    _slotBoxes = StudioController
                                        .generateDefaultFreeformSlots(4, 2);
                                    _activeSlotIdx = 0;
                                  }),
                                ),
                                ChoiceChip(
                                  label: const Text('Polos (Warna Solid)'),
                                  selected: _presetDesignTheme == null &&
                                      _imageUrlCtrl.text.isEmpty,
                                  onSelected: (_) => setState(() {
                                    _presetDesignTheme = null;
                                    _imageUrlCtrl.clear();
                                  }),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _imageUrlCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText:
                                    'Atau Paste URL Gambar Desain Sendiri (PNG Transparan / JPG)',
                                hintText:
                                    'https://contoh.com/desain-frame-kamu.png',
                                prefixIcon: const Icon(Icons.link),
                                isDense: true,
                                filled: true,
                                fillColor: const Color(0xFF111827),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 16,
                              runSpacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Layer Desain: ',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    SegmentedButton<DesignLayerMode>(
                                      segments: const [
                                        ButtonSegment(
                                          value: DesignLayerMode.background,
                                          label: Text(
                                            'Background',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                        ButtonSegment(
                                          value: DesignLayerMode.overlay,
                                          label: Text(
                                            'PNG Overlay',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                      ],
                                      selected: {_layerMode},
                                      onSelectionChanged: (v) =>
                                          setState(() => _layerMode = v.first),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Rasio Kanvas: ',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    ...['1:2', '2:3', '1:1', '9:16'].map((r) {
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 4),
                                        child: ChoiceChip(
                                          label: Text(
                                            r,
                                            style:
                                                const TextStyle(fontSize: 11),
                                          ),
                                          selected: _canvasRatio == r,
                                          onSelected: (_) => setState(
                                            () => _canvasRatio = r,
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 20,
                        runSpacing: 20,
                        children: [
                          SizedBox(
                            width: 300,
                            child: Column(
                              children: [
                                const Text(
                                  'Kanvas Visual (Geser Kotak Slot Foto)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFF5D0FE),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                AspectRatio(
                                  aspectRatio: _editorAspectRatio,
                                  child: LayoutBuilder(
                                    builder: (context, constraints) {
                                      final cW = constraints.maxWidth;
                                      final cH = constraints.maxHeight;

                                      final previewLayout = PhotoLayoutModel(
                                        id: 'temp',
                                        name: 'temp',
                                        slots: _slotBoxes.length,
                                        cols: 1,
                                        frameColor: _frameColor,
                                        textColor: _textColor,
                                        accentTag: 'Custom',
                                        watermark: _watermarkCtrl.text,
                                        customDesignPresetTheme:
                                            _presetDesignTheme,
                                        customDesignImageUrl:
                                            _imageUrlCtrl.text.trim(),
                                        designLayerMode: _layerMode,
                                        canvasRatio: _canvasRatio,
                                        customSlots: _slotBoxes,
                                      );

                                      return Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          PhotoStripRenderer(
                                            layout: previewLayout,
                                            filter: controller.activeFilter,
                                            photos: samplePhotos,
                                          ),
                                          ...List.generate(_slotBoxes.length,
                                              (idx) {
                                            final slot = _slotBoxes[idx];
                                            final isActive =
                                                _activeSlotIdx == idx;
                                            final left =
                                                (slot.x / 100.0) * cW;
                                            final top =
                                                (slot.y / 100.0) * cH;
                                            final width =
                                                (slot.w / 100.0) * cW;
                                            final height =
                                                (slot.h / 100.0) * cH;

                                            return Positioned(
                                              left: left,
                                              top: top,
                                              width: width,
                                              height: height,
                                              child: GestureDetector(
                                                onTap: () => setState(
                                                  () => _activeSlotIdx = idx,
                                                ),
                                                onPanUpdate: (details) {
                                                  setState(() {
                                                    _activeSlotIdx = idx;
                                                    final dxPct =
                                                        (details.delta.dx /
                                                                cW) *
                                                            100.0;
                                                    final dyPct =
                                                        (details.delta.dy /
                                                                cH) *
                                                            100.0;
                                                    _updateActiveSlot(
                                                      x: slot.x + dxPct,
                                                      y: slot.y + dyPct,
                                                    );
                                                  });
                                                },
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.black38,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      slot.radius,
                                                    ),
                                                    border: Border.all(
                                                      color: isActive
                                                          ? const Color(
                                                              0xFFD946EF,
                                                            )
                                                          : Colors.white70,
                                                      width: isActive ? 2.5 : 1,
                                                    ),
                                                  ),
                                                  child: Stack(
                                                    children: [
                                                      Center(
                                                        child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color:
                                                                Colors.black87,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                              6,
                                                            ),
                                                          ),
                                                          child: Text(
                                                            'SLOT #${idx + 1}',
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 10,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                      if (isActive)
                                                        Positioned(
                                                          right: 0,
                                                          bottom: 0,
                                                          child:
                                                              GestureDetector(
                                                            onPanUpdate:
                                                                (details) {
                                                              final dwPct =
                                                                  (details.delta
                                                                              .dx /
                                                                          cW) *
                                                                      100.0;
                                                              final dhPct =
                                                                  (details.delta
                                                                              .dy /
                                                                          cH) *
                                                                      100.0;
                                                              _updateActiveSlot(
                                                                w: slot.w +
                                                                    dwPct,
                                                                h: slot.h +
                                                                    dhPct,
                                                              );
                                                            },
                                                            child: Container(
                                                              width: 22,
                                                              height: 22,
                                                              decoration:
                                                                  const BoxDecoration(
                                                                color: Color(
                                                                  0xFFD946EF,
                                                                ),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .only(
                                                                  topLeft: Radius
                                                                      .circular(
                                                                    6,
                                                                  ),
                                                                ),
                                                              ),
                                                              child: const Icon(
                                                                Icons
                                                                    .open_in_full,
                                                                size: 13,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            );
                                          }),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Tips: Geser kotak SLOT # secara langsung atau tarik sudut kanan bawah untuk mengubah ukuran.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 360,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      '2. Atur Jumlah & Ukuran Slot',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        FilledButton.tonalIcon(
                                          onPressed: _addSlotBox,
                                          icon: const Icon(Icons.add, size: 15),
                                          label: const Text(
                                            'Slot',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        IconButton(
                                          tooltip: 'Hapus Slot Aktif',
                                          onPressed: _removeActiveSlotBox,
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.redAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  children:
                                      List.generate(_slotBoxes.length, (i) {
                                    return ChoiceChip(
                                      label: Text(
                                        'Slot #${i + 1}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      selected: _activeSlotIdx == i,
                                      onSelected: (_) =>
                                          setState(() => _activeSlotIdx = i),
                                    );
                                  }),
                                ),
                                const SizedBox(height: 10),
                                if (_slotBoxes.isNotEmpty) ...[
                                  _buildCompactSlider(
                                    label: 'Lebar Slot (Width)',
                                    value: _slotBoxes[_activeSlotIdx].w,
                                    min: 12,
                                    max: 95,
                                    suffix: '%',
                                    onChanged: (v) => _updateActiveSlot(w: v),
                                  ),
                                  _buildCompactSlider(
                                    label: 'Tinggi Slot (Height)',
                                    value: _slotBoxes[_activeSlotIdx].h,
                                    min: 10,
                                    max: 90,
                                    suffix: '%',
                                    onChanged: (v) => _updateActiveSlot(h: v),
                                  ),
                                  _buildCompactSlider(
                                    label: 'Lengkungan Sudut (Radius)',
                                    value: _slotBoxes[_activeSlotIdx].radius,
                                    min: 0,
                                    max: 36,
                                    suffix: 'px',
                                    onChanged: (v) =>
                                        _updateActiveSlot(radius: v),
                                  ),
                                  _buildCompactSlider(
                                    label: 'Rotasi Kemiringan',
                                    value: _slotBoxes[_activeSlotIdx].rotation,
                                    min: -20,
                                    max: 20,
                                    suffix: '°',
                                    onChanged: (v) =>
                                        _updateActiveSlot(rotation: v),
                                  ),
                                ],
                                const Divider(height: 20),
                                TextField(
                                  controller: _nameCtrl,
                                  decoration: const InputDecoration(
                                    labelText: '3. Nama Layout Baru / Custom',
                                    hintText: 'Contoh: Birthday Frame 2026',
                                    isDense: true,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _watermarkCtrl,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'Teks Watermark Bawah',
                                    isDense: true,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: _handleSaveLayout,
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 15,
                                      ),
                                    ),
                                    icon: const Icon(Icons.save_outlined),
                                    label: Text(
                                      _editingLayoutId != null
                                          ? 'Simpan Perubahan Layout'
                                          : 'Simpan Desain & Gunakan Layout Ini',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required String suffix,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 11)),
            Text(
              '${value.round()}$suffix',
              style: const TextStyle(
                fontSize: 11,
                fontFamily: 'monospace',
                color: Color(0xFFF5D0FE),
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}