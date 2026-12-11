import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../main.dart';

import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/services/design_image_processor.dart';
import 'package:bussines_intelligence/services/slot_detector.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'components/photo_strip_renderer.dart';
import 'components/ui_kit.dart';

class DesignUploadFile {
  final String name;
  final Uint8List bytes;

  const DesignUploadFile({required this.name, required this.bytes});
}

typedef DesignFilePickerCallback = Future<DesignUploadFile?> Function();
typedef DesignDetectorCallback = Future<SlotDetectionResult> Function(
  Uint8List bytes,
  SlotDetectionSensitivity sensitivity,
);
typedef DesignImagePreparerCallback = Future<PreparedDesignImage> Function(
  Uint8List bytes,
  bool preserveAlpha,
);

class LayoutManagerView extends StatefulWidget {
  final DesignFilePickerCallback? filePickerOverride;
  final DesignDetectorCallback? detectorOverride;
  final DesignImagePreparerCallback? imagePreparerOverride;

  const LayoutManagerView({
    super.key,
    this.filePickerOverride,
    this.detectorOverride,
    this.imagePreparerOverride,
  });

  @override
  State<LayoutManagerView> createState() => _LayoutManagerViewState();
}

class _LayoutManagerViewState extends State<LayoutManagerView> {
  int _mode = 0; // 0: koleksi, 1: editor
  String? _editingLayoutId;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _watermarkCtrl = TextEditingController(
    text: 'CUSTOM EDITION • 2026',
  );
  Uint8List? _uploadedDesignBytes;
  String? _uploadedDesignName;
  double? _customAspectRatio;

  Color _frameColor = const Color(0xFFFFF1F2);
  Color _textColor = const Color(0xFF9F1239);
  String? _presetDesignTheme = 'cloud-strip';
  DesignLayerMode _layerMode = DesignLayerMode.background;
  String _canvasRatio = '1:2';

  late List<CustomSlotBox> _slotBoxes;
  int _activeSlotIdx = 0;

  bool _isDetecting = false;
  SlotDetectionResult? _detectionResult;
  Uint8List? _detectionSourceBytes;
  SlotDetectionSensitivity _detectionSensitivity =
      SlotDetectionSensitivity.medium;
  int _detectionOperation = 0;
  final GlobalKey _slotSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 1);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _watermarkCtrl.dispose();
    super.dispose();
  }

  double get _editorAspectRatio {
    if (_canvasRatio == 'Asli' &&
        _customAspectRatio != null &&
        _customAspectRatio! > 0) {
      return _customAspectRatio!;
    }
    return PhotoLayoutModel.parseAspectRatio(_canvasRatio);
  }

  String get _editorTitle =>
      _editingLayoutId != null ? 'Edit Layout' : 'Buat Layout Baru';

  void _startNewLayout() {
    setState(() {
      _mode = 1;
      _editingLayoutId = null;
      _nameCtrl.clear();
      _watermarkCtrl.text = 'CUSTOM EDITION • 2026';
      _uploadedDesignBytes = null;
      _uploadedDesignName = null;
      _customAspectRatio = null;
      _frameColor = const Color(0xFFFFF1F2);
      _textColor = const Color(0xFF9F1239);
      _presetDesignTheme = 'cloud-strip';
      _layerMode = DesignLayerMode.background;
      _canvasRatio = '1:2';
      _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 1);
      _activeSlotIdx = 0;
      _detectionOperation++;
      _isDetecting = false;
      _detectionResult = null;
      _detectionSourceBytes = null;
    });
  }

  void _loadExistingLayoutIntoEditor(PhotoLayoutModel item) {
    setState(() {
      _mode = 1;
      _editingLayoutId = item.id;
      _nameCtrl.text = item.name;
      _watermarkCtrl.text = item.watermark;
      _frameColor = item.frameColor;
      _textColor = item.textColor;
      _presetDesignTheme = item.customDesignPresetTheme;
      _uploadedDesignBytes = item.customDesignBytes;
      _uploadedDesignName = item.customDesignBytes != null
          ? 'Desain tersimpan'
          : null;
      _customAspectRatio = item.customAspectRatio;
      _layerMode = item.designLayerMode;
      _canvasRatio = item.canvasRatio;
      _slotBoxes = item.customSlots != null && item.customSlots!.isNotEmpty
          ? item.customSlots!.map((s) => s.copyWith()).toList()
          : StudioController.generateDefaultFreeformSlots(
              item.slots,
              item.cols,
            );
      _activeSlotIdx = 0;
      _detectionOperation++;
      _isDetecting = false;
      _detectionResult = null;
      _detectionSourceBytes = item.customDesignBytes;
    });
  }

  void _applyPresetTheme(String? theme) {
    setState(() {
      _presetDesignTheme = theme;
      _uploadedDesignBytes = null;
      _uploadedDesignName = null;
      _customAspectRatio = null;
      _activeSlotIdx = 0;
      _detectionOperation++;
      _isDetecting = false;
      _detectionResult = null;
      _detectionSourceBytes = null;

      switch (theme) {
        case 'cloud-strip':
        case 'cherry':
          _frameColor = const Color(0xFFFFF1F2);
          _textColor = const Color(0xFF9F1239);
          _canvasRatio = '1:2';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 1);
          break;
        case 'checker':
          _frameColor = const Color(0xFFFFF7ED);
          _textColor = const Color(0xFF9A3412);
          _canvasRatio = '2:3';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 2);
          break;
        case 'heart':
          _frameColor = const Color(0xFFFDF2F8);
          _textColor = const Color(0xFFBE185D);
          _canvasRatio = '2:3';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 2);
          break;
        case 'film-35':
          _frameColor = const Color(0xFF18181B);
          _textColor = const Color(0xFFFDE68A);
          _canvasRatio = '1:2';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 1);
          break;
        case 'magazine':
          _frameColor = Colors.white;
          _textColor = const Color(0xFF111827);
          _canvasRatio = '2:3';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(1, 1);
          break;
        case 'ticket':
          _frameColor = const Color(0xFFFFFBEB);
          _textColor = const Color(0xFF92400E);
          _canvasRatio = '2:3';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(3, 1);
          break;
        case 'scrapbook':
          _frameColor = const Color(0xFFFEFCE8);
          _textColor = const Color(0xFF713F12);
          _canvasRatio = '2:3';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(3, 1);
          break;
        case 'y2k-chrome':
          _frameColor = const Color(0xFFE0E7FF);
          _textColor = const Color(0xFF312E81);
          _canvasRatio = '1:2';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 1);
          break;
        case 'floral-lace':
          _frameColor = const Color(0xFFFFF1F2);
          _textColor = const Color(0xFF9F1239);
          _canvasRatio = '2:3';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 2);
          break;
        case 'arcade-overlay':
          _frameColor = const Color(0xFF0F172A);
          _textColor = const Color(0xFF38BDF8);
          _canvasRatio = '2:3';
          _layerMode = DesignLayerMode.overlay;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 2);
          break;
        case 'y2k-cyber':
          _frameColor = const Color(0xFFFDF2F8);
          _textColor = const Color(0xFF581C87);
          _canvasRatio = '1:2';
          _layerMode = DesignLayerMode.background;
          _slotBoxes = StudioController.generateDefaultFreeformSlots(4, 1);
          break;
        default:
          _presetDesignTheme = null;
          _layerMode = DesignLayerMode.background;
          break;
      }
    });
  }

  void _addSlotBox() {
    if (_slotBoxes.length >= 6) {
      _toast('Maksimal 6 slot foto dalam 1 layout.');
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
      _toast('Minimal harus ada 1 slot foto.');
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

  void _toast(String message, {SnackBarAction? action}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message), action: action));
  }

  Future<void> _pickDesignFile() async {
    if (_isDetecting) return;
    try {
      final picked = widget.filePickerOverride != null
          ? await widget.filePickerOverride!()
          : await _pickDesignFromPlatform();
      if (picked == null || !mounted) return;
      await _detectAndActivate(picked.name, picked.bytes);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isDetecting = false);
      _toast(_friendlyProcessingError(error));
    }
  }

  Future<DesignUploadFile?> _pickDesignFromPlatform() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Pilih File Foto / Desain Frame',
      type: FileType.image,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return DesignUploadFile(name: file.name, bytes: bytes);
  }

  Future<({SlotDetectionResult result, PreparedDesignImage prepared})>
  _analyzeAndPrepare(Uint8List bytes) async {
    final detector = widget.detectorOverride;
    final result = detector != null
        ? await detector(bytes, _detectionSensitivity)
        : await SlotDetector.analyzeDesign(
            bytes,
            sensitivity: _detectionSensitivity,
          );
    if (result.slots.isEmpty) {
      throw const SlotDetectionException(
        'Area foto tidak ditemukan. Gunakan Atur manual.',
      );
    }

    final preparer = widget.imagePreparerOverride;
    final prepared = preparer != null
        ? await preparer(bytes, result.hasTransparency)
        : await DesignImageProcessor.prepare(
            bytes,
            preserveAlpha: result.hasTransparency,
          );
    return (result: result, prepared: prepared);
  }

  Future<void> _detectAndActivate(String name, Uint8List bytes) async {
    final operation = ++_detectionOperation;
    setState(() => _isDetecting = true);
    try {
      final analysis = await _analyzeAndPrepare(bytes);
      if (!mounted || operation != _detectionOperation) return;

      final result = analysis.result;
      final prepared = analysis.prepared;
      final boxes = _toDetectedSlotBoxes(result.slots);
      setState(() {
        _uploadedDesignBytes = prepared.bytes;
        _uploadedDesignName = name;
        _customAspectRatio = result.aspectRatio;
        _canvasRatio = 'Asli';
        _presetDesignTheme = null;
        _layerMode = result.layerMode;
        _slotBoxes = boxes;
        _activeSlotIdx = 0;
        _detectionResult = result;
        _detectionSourceBytes = bytes;
        if (_nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = _nameFromFile(name);
        }
      });

      debugPrint(
        '[Layout] "$name" terdeteksi ${result.slots.length} slot '
        '(${result.method.name}).',
      );
      await _autoSaveDetectedLayout(result, operation: operation);
    } catch (error) {
      if (!mounted || operation != _detectionOperation) return;
      setState(() => _isDetecting = false);
      _toast(_friendlyProcessingError(error));
    }
  }

  Future<void> _redetectSlots() async {
    if (_isDetecting) return;
    final source = _detectionSourceBytes ?? _uploadedDesignBytes;
    if (source == null) {
      _toast('Upload gambar frame terlebih dahulu.');
      return;
    }

    final operation = ++_detectionOperation;
    setState(() => _isDetecting = true);
    try {
      final analysis = await _analyzeAndPrepare(source);
      if (!mounted || operation != _detectionOperation) return;

      final result = analysis.result;
      final prepared = analysis.prepared;
      setState(() {
        _uploadedDesignBytes = prepared.bytes;
        _customAspectRatio = result.aspectRatio;
        _canvasRatio = 'Asli';
        _layerMode = result.layerMode;
        _slotBoxes = _toDetectedSlotBoxes(result.slots);
        _activeSlotIdx = 0;
        _detectionResult = result;
      });
      await _autoSaveDetectedLayout(result, operation: operation);
    } catch (error) {
      if (!mounted || operation != _detectionOperation) return;
      setState(() => _isDetecting = false);
      _toast(_friendlyProcessingError(error));
    }
  }

  Future<void> _autoSaveDetectedLayout(
    SlotDetectionResult result, {
    required int operation,
  }) async {
    if (!mounted || operation != _detectionOperation) return;
    final controller = StudioControllerScope.of(context);
    final error = await controller.saveOrUpdateCustomLayout(
      existingId: _editingLayoutId,
      name: _nameCtrl.text,
      frameColor: _frameColor,
      textColor: _textColor,
      watermark: _watermarkCtrl.text,
      customDesignPresetTheme: null,
      customDesignBytes: _uploadedDesignBytes,
      designLayerMode: _layerMode,
      canvasRatio: 'Asli',
      customAspectRatio: _customAspectRatio,
      customSlots: _slotBoxes,
    );
    if (!mounted || operation != _detectionOperation) return;

    setState(() => _isDetecting = false);
    if (error != null) {
      _toast('Slot terdeteksi, tetapi layout gagal disimpan: $error');
      return;
    }

    final savedId = controller.selectedLayoutId;
    final persistenceNotice = controller.consumePersistenceNotice();
    final successMessage = persistenceNotice != null
        ? 'Terdeteksi ${result.slots.length} slot. $persistenceNotice'
        : result.isFallback
        ? 'Slot diperkirakan, geser kalau perlu. Layout siap dipakai.'
        : 'Terdeteksi ${result.slots.length} slot. Layout siap dipakai.';
    _toast(
      successMessage,
      action: SnackBarAction(
        label: 'Pakai sekarang',
        onPressed: () => _useLayout(savedId),
      ),
    );
  }

  List<CustomSlotBox> _toDetectedSlotBoxes(List<SlotRect> slots) {
    return slots
        .take(6)
        .toList()
        .asMap()
        .entries
        .map((entry) {
          final box = entry.value;
          final x = (box.x * 100).clamp(0.0, 100.0).toDouble();
          final y = (box.y * 100).clamp(0.0, 100.0).toDouble();
          final w = (box.w * 100).clamp(0.0, 100.0 - x).toDouble();
          final h = (box.h * 100).clamp(0.0, 100.0 - y).toDouble();
          return CustomSlotBox(
            id: 'slot-${entry.key + 1}',
            x: x,
            y: y,
            w: w,
            h: h,
            radius: 0,
            rotation: 0,
          );
        })
        .toList(growable: false);
  }

  String _nameFromFile(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    final base = dotIndex > 0 ? fileName.substring(0, dotIndex) : fileName;
    final cleaned = base
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty ? 'Frame Custom' : cleaned;
  }

  String _friendlyProcessingError(Object error) {
    if (error is SlotDetectionException) return error.message;
    if (error is DesignImageException) return error.message;
    if (error is FormatException) {
      return 'Format gambar tidak didukung. Coba PNG atau JPG.';
    }
    return 'Gagal memproses gambar. Coba file PNG atau JPG lain.';
  }

  void _scrollToSlotEditor() {
    final sectionContext = _slotSectionKey.currentContext;
    if (sectionContext == null) return;
    Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 300),
      alignment: 0.08,
    );
  }

  void _clearUploadedDesign() {
    setState(() {
      _detectionOperation++;
      _isDetecting = false;
      _detectionResult = null;
      _detectionSourceBytes = null;
      _uploadedDesignBytes = null;
      _uploadedDesignName = null;
      _customAspectRatio = null;
      _layerMode = DesignLayerMode.background;
      if (_canvasRatio == 'Asli') _canvasRatio = '2:3';
    });
  }

  Future<void> _handleDeleteLayout(PhotoLayoutModel item) async {
    final controller = StudioControllerScope.of(context);
    if (!item.isCustom) {
      _toast('Layout bawaan tidak dapat dihapus.');
      return;
    }
    final error = await controller.deleteCustomLayout(item.id);
    if (!mounted) return;
    if (error != null) {
      _toast(error);
      return;
    }
    if (_editingLayoutId == item.id) {
      setState(() {
        _editingLayoutId = null;
        _nameCtrl.clear();
      });
    }
    _toast(
      controller.selectedLayoutId == controller.defaultLayout.id
          ? 'Layout "${item.name}" dihapus. Kembali ke layout bawaan.'
          : 'Layout "${item.name}" berhasil dihapus.',
      action: SnackBarAction(
        label: 'Pakai sekarang',
        onPressed: _useActiveLayout,
      ),
    );
  }

  void _useActiveLayout() {
    if (!mounted) return;
    _useLayout(StudioControllerScope.of(context).selectedLayoutId);
  }

  void _useLayout(String layoutId) {
    if (!mounted) return;
    final controller = StudioControllerScope.of(context);
    controller.selectLayout(layoutId);
    controller.setTabIndex(0);
    _toast('Layout "${controller.activeLayout.name}" siap dipakai.');
  }

  Future<void> _handleSaveLayout() async {
    final controller = StudioControllerScope.of(context);
    final error = await controller.saveOrUpdateCustomLayout(
      existingId: _editingLayoutId,
      name: _nameCtrl.text,
      frameColor: _frameColor,
      textColor: _textColor,
      watermark: _watermarkCtrl.text,
      customDesignPresetTheme: _presetDesignTheme,
      customDesignBytes: _uploadedDesignBytes,
      designLayerMode: _layerMode,
      canvasRatio: _canvasRatio,
      customAspectRatio: _canvasRatio == 'Asli' ? _customAspectRatio : null,
      customSlots: _slotBoxes,
    );
    if (!mounted) return;
    if (error != null) {
      _toast(error);
      return;
    }

    final savedId = controller.selectedLayoutId;
    final savedName = controller.activeLayout.name;
    final wasEditing = _editingLayoutId != null;
    setState(() {
      _editingLayoutId = savedId;
      _mode = 0;
    });
    _toast(
      wasEditing
          ? 'Perubahan layout "$savedName" disimpan dan langsung aktif.'
          : 'Layout "$savedName" disimpan dan langsung aktif.',
      action: SnackBarAction(
        label: 'Pakai sekarang',
        onPressed: () => _useLayout(savedId),
      ),
    );
  }

  Widget _buildCollection(StudioController controller) {
    final samplePhotos = controller.historyList.isNotEmpty
        ? controller.historyList.first.photos
        : StudioController.defaultSampleShots;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1100
            ? 4
            : constraints.maxWidth >= 820
            ? 3
            : constraints.maxWidth >= 540
            ? 2
            : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: controller.allLayouts.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: columns == 1 ? 350 : 328,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
          ),
          itemBuilder: (context, index) {
            final layout = controller.allLayouts[index];
            final selected = layout.id == controller.selectedLayoutId;
            return SoftCard(
              padding: EdgeInsets.zero,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 1.8 : 1,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.surfaceMuted
                            : AppColors.surfaceSoft,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppSpacing.radiusLg),
                        ),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: PhotoStripRenderer(
                              layout: layout,
                              filter: controller.activeFilter,
                              photos: samplePhotos,
                              compact: true,
                            ),
                          ),
                          Positioned(
                            top: 0,
                            left: 0,
                            child: PillBadge(
                              label: layout.isCustom
                                  ? 'Custom'
                                  : layout.accentTag,
                              icon: layout.isCustom
                                  ? Icons.brush_rounded
                                  : Icons.auto_awesome_rounded,
                              background: Colors.white.withValues(alpha: 0.9),
                              foreground: AppColors.primaryDeep,
                            ),
                          ),
                          if (selected)
                            const Positioned(
                              top: 0,
                              right: 0,
                              child: PillBadge(
                                label: 'Dipakai',
                                icon: Icons.check_rounded,
                                background: AppColors.primary,
                                foreground: Colors.white,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          layout.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${layout.slots} slot • ${layout.canvasRatio}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.inkFaint,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: () {
                                  controller.selectLayout(layout.id);
                                  _toast(
                                    'Layout "${layout.name}" siap dipakai.',
                                    action: SnackBarAction(
                                      label: 'Pakai sekarang',
                                      onPressed: () => _useLayout(layout.id),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                child: const Text(
                                  'Pakai',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                            if (layout.isCustom) ...[
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Edit layout',
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    _loadExistingLayoutIntoEditor(layout),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                              ),
                              IconButton(
                                tooltip: 'Hapus layout',
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _handleDeleteLayout(layout),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPresetChips() {
    const presets = <String, String>{
      'cloud-strip': 'Cloud',
      'cherry': 'Cherry',
      'checker': 'Checker',
      'heart': 'Heart',
      'film-35': 'Film',
      'magazine': 'Magazine',
      'ticket': 'Ticket',
      'scrapbook': 'Scrapbook',
      'y2k-chrome': 'Y2K',
      'floral-lace': 'Floral',
      'arcade-overlay': 'Arcade',
    };
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        ChoiceChip(
          label: const Text('Solid'),
          selected: _presetDesignTheme == null && _uploadedDesignBytes == null,
          onSelected: (_) => _applyPresetTheme(null),
        ),
        for (final entry in presets.entries)
          ChoiceChip(
            label: Text(entry.value),
            selected: _presetDesignTheme == entry.key,
            onSelected: (_) => _applyPresetTheme(entry.key),
          ),
      ],
    );
  }

  Widget _buildCanvas(StudioController controller) {
    final samplePhotos = controller.historyList.isNotEmpty
        ? controller.historyList.first.photos
        : StudioController.defaultSampleShots;

    final previewLayout = PhotoLayoutModel(
      id: 'temp',
      name: 'temp',
      slots: _slotBoxes.length,
      cols: 1,
      frameColor: _frameColor,
      textColor: _textColor,
      accentTag: 'Custom',
      watermark: _watermarkCtrl.text,
      customDesignPresetTheme: _presetDesignTheme,
      customDesignBytes: _uploadedDesignBytes,
      customAspectRatio: _canvasRatio == 'Asli' ? _customAspectRatio : null,
      designLayerMode: _layerMode,
      canvasRatio: _canvasRatio,
      customSlots: _slotBoxes,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.open_with_rounded,
                size: 14,
                color: AppColors.primaryDeep,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Kanvas Visual',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDeep,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _isDetecting
                      ? 'Mendeteksi slot...'
                      : _detectionResult?.summary ??
                            'Geser slot untuk atur posisi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.inkFaint,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 440, maxWidth: 340),
              child: AspectRatio(
                aspectRatio: _editorAspectRatio,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cW = constraints.maxWidth;
                    final cH = constraints.maxHeight;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        PhotoStripRenderer(
                          layout: previewLayout,
                          filter: controller.activeFilter,
                          photos: samplePhotos,
                        ),
                        ...List.generate(_slotBoxes.length, (idx) {
                          final slot = _slotBoxes[idx];
                          final isActive = _activeSlotIdx == idx;
                          final left = (slot.x / 100.0) * cW;
                          final top = (slot.y / 100.0) * cH;
                          final width = (slot.w / 100.0) * cW;
                          final height = (slot.h / 100.0) * cH;

                          return Positioned(
                            left: left,
                            top: top,
                            width: width,
                            height: height,
                            child: GestureDetector(
                              onTap: () => setState(() => _activeSlotIdx = idx),
                              onPanUpdate: (details) {
                                setState(() {
                                  _activeSlotIdx = idx;
                                  final dxPct = (details.delta.dx / cW) * 100.0;
                                  final dyPct = (details.delta.dy / cH) * 100.0;
                                  _updateActiveSlot(
                                    x: slot.x + dxPct,
                                    y: slot.y + dyPct,
                                  );
                                });
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? AppColors.primary.withValues(
                                          alpha: 0.12,
                                        )
                                      : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(
                                    slot.radius,
                                  ),
                                  border: Border.all(
                                    color: isActive
                                        ? AppColors.primary
                                        : Colors.white.withValues(alpha: 0.8),
                                    width: isActive ? 2.5 : 1,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: 0.65,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                        child: Text(
                                          'SLOT ${idx + 1}',
                                          style: const TextStyle(
                                            fontSize: 8.5,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (isActive)
                                      Positioned(
                                        right: 0,
                                        bottom: 0,
                                        child: GestureDetector(
                                          onPanUpdate: (details) {
                                            final dwPct =
                                                (details.delta.dx / cW) * 100.0;
                                            final dhPct =
                                                (details.delta.dy / cH) * 100.0;
                                            _updateActiveSlot(
                                              w: slot.w + dwPct,
                                              h: slot.h + dhPct,
                                            );
                                          },
                                          child: Container(
                                            width: 22,
                                            height: 22,
                                            decoration: const BoxDecoration(
                                              color: AppColors.primary,
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(6),
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.open_in_full_rounded,
                                              size: 12,
                                              color: Colors.white,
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
                        if (_isDetecting)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: ColoredBox(
                                color: Colors.black.withValues(alpha: 0.48),
                                child: const Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.4,
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Menganalisis gambar...',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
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
          const SizedBox(height: 8),
          Text(
            'Tips: drag kotak slot, lalu tarik sudut kanan bawah untuk resize.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9.5,
              color: AppColors.inkFaint.withValues(alpha: 0.95),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditor(StudioController controller) {
    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _editorTitle,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.ink,
                      ),
                    ),
                    const Text(
                      'Import frame, atur posisi slot, lalu simpan ke koleksi.',
                      style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => setState(() => _mode = 0),
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Koleksi'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final split = constraints.maxWidth >= 820;
              final canvas = _buildCanvas(controller);
              final controls = _buildEditorControls(controller);
              if (split) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 380, child: canvas),
                    const SizedBox(width: 18),
                    Expanded(child: controls),
                  ],
                );
              }
              return Column(
                children: [canvas, const SizedBox(height: 16), controls],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEditorControls(StudioController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EditorSection(
          step: '1',
          title: 'Desain Frame',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPresetChips(),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const ValueKey('design-upload-button'),
                onPressed: _isDetecting ? null : _pickDesignFile,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(
                  _isDetecting
                      ? 'Mendeteksi slot...'
                      : _uploadedDesignName != null
                      ? 'Ganti File ($_uploadedDesignName)'
                      : 'Upload File PNG / JPG',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_isDetecting) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(minHeight: 3),
              ],
              if (_uploadedDesignBytes != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        _uploadedDesignBytes!,
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Desain custom aktif',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _clearUploadedDesign,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.danger,
                        size: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Sensitivitas deteksi:',
                  style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 4),
                SegmentedButton<SlotDetectionSensitivity>(
                  key: const ValueKey('slot-detection-sensitivity'),
                  segments: const [
                    ButtonSegment(
                      value: SlotDetectionSensitivity.low,
                      label: Text('Rendah', style: TextStyle(fontSize: 10)),
                    ),
                    ButtonSegment(
                      value: SlotDetectionSensitivity.medium,
                      label: Text('Sedang', style: TextStyle(fontSize: 10)),
                    ),
                    ButtonSegment(
                      value: SlotDetectionSensitivity.high,
                      label: Text('Tinggi', style: TextStyle(fontSize: 10)),
                    ),
                  ],
                  selected: {_detectionSensitivity},
                  onSelectionChanged: _isDetecting
                      ? null
                      : (values) => setState(
                          () => _detectionSensitivity = values.first,
                        ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('slot-redetect-button'),
                      onPressed: _isDetecting ? null : _redetectSlots,
                      icon: const Icon(Icons.autorenew_rounded, size: 16),
                      label: const Text('Deteksi ulang'),
                    ),
                    TextButton.icon(
                      key: const ValueKey('slot-manual-button'),
                      onPressed: _isDetecting ? null : _scrollToSlotEditor,
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: const Text('Atur manual'),
                    ),
                  ],
                ),
                if (_detectionResult != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _detectionResult!.isFallback
                        ? 'Slot diperkirakan, geser kalau perlu.'
                        : _detectionResult!.summary,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 8),
              const SizedBox(height: 10),
              const Text(
                'Layer:',
                style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 4),
              SegmentedButton<DesignLayerMode>(
                segments: const [
                  ButtonSegment(
                    value: DesignLayerMode.background,
                    label: Text('Background', style: TextStyle(fontSize: 10)),
                  ),
                  ButtonSegment(
                    value: DesignLayerMode.overlay,
                    label: Text('Overlay', style: TextStyle(fontSize: 10)),
                  ),
                ],
                selected: {_layerMode},
                onSelectionChanged: (v) => setState(() => _layerMode = v.first),
              ),
              const SizedBox(height: 10),
              const Text(
                'Rasio:',
                style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children:
                    [
                      if (_customAspectRatio != null) 'Asli',
                      '1:2',
                      '2:3',
                      '1:1',
                      '4:5',
                      '9:16',
                      '3:2',
                    ].map((ratio) {
                      return ChoiceChip(
                        label: Text(
                          ratio,
                          style: const TextStyle(fontSize: 10),
                        ),
                        selected: _canvasRatio == ratio,
                        onSelected: (_) => setState(() => _canvasRatio = ratio),
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _EditorSection(
          key: _slotSectionKey,
          step: '2',
          title: 'Slot Foto',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.tonalIcon(
                onPressed: _addSlotBox,
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text('Slot', style: TextStyle(fontSize: 10.5)),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Hapus slot aktif',
                visualDensity: VisualDensity.compact,
                onPressed: _removeActiveSlotBox,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                  size: 19,
                ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(_slotBoxes.length, (i) {
                  return ChoiceChip(
                    label: Text(
                      'Slot ${i + 1}',
                      style: const TextStyle(fontSize: 10),
                    ),
                    selected: _activeSlotIdx == i,
                    onSelected: (_) => setState(() => _activeSlotIdx = i),
                  );
                }),
              ),
              if (_slotBoxes.isNotEmpty) ...[
                const SizedBox(height: 8),
                _compactSlider(
                  label: 'Lebar',
                  value: _slotBoxes[_activeSlotIdx].w,
                  min: 12,
                  max: 95,
                  suffix: '%',
                  onChanged: (v) => _updateActiveSlot(w: v),
                ),
                _compactSlider(
                  label: 'Tinggi',
                  value: _slotBoxes[_activeSlotIdx].h,
                  min: 10,
                  max: 92,
                  suffix: '%',
                  onChanged: (v) => _updateActiveSlot(h: v),
                ),
                _compactSlider(
                  label: 'Radius Sudut',
                  value: _slotBoxes[_activeSlotIdx].radius,
                  min: 0,
                  max: 36,
                  suffix: 'px',
                  onChanged: (v) => _updateActiveSlot(radius: v),
                ),
                _compactSlider(
                  label: 'Rotasi',
                  value: _slotBoxes[_activeSlotIdx].rotation,
                  min: -20,
                  max: 20,
                  suffix: '°',
                  onChanged: (v) => _updateActiveSlot(rotation: v),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _EditorSection(
          step: '3',
          title: 'Detail Layout',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Layout',
                  hintText: 'Contoh: Birthday Frame 2026',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _watermarkCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Teks Watermark',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final useNow = OutlinedButton.icon(
                    onPressed: _editingLayoutId == null
                        ? null
                        : _useActiveLayout,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text(
                      'Pakai Sekarang',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                  final save = GradientButton(
                    label: _editingLayoutId != null
                        ? 'Simpan Perubahan'
                        : 'Simpan Layout',
                    icon: Icons.save_rounded,
                    onPressed: _handleSaveLayout,
                  );
                  if (constraints.maxWidth < 360) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [useNow, const SizedBox(height: 8), save],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: useNow),
                      const SizedBox(width: 8),
                      Expanded(child: save),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _compactSlider({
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
            Text(
              label,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppColors.inkSoft,
              ),
            ),
            Text(
              '${value.round()}$suffix',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDeep,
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

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _mode == 0 ? 'Koleksi Layout' : 'Layout Editor',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: AppColors.ink,
                          ),
                        ),
                        const Text(
                          'Pilih frame favorit atau rancang layout photobooth milikmu sendiri.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SegmentedButton<int>(
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.grid_view_rounded, size: 15),
                        label: Text('Koleksi'),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.design_services_rounded, size: 15),
                        label: Text('Buat'),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (value) {
                      if (value.first == 1 && _editingLayoutId == null) {
                        _startNewLayout();
                      } else {
                        setState(() => _mode = value.first);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_mode == 0)
                _buildCollection(controller)
              else
                _buildEditor(controller),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorSection extends StatelessWidget {
  final String step;
  final String title;
  final Widget child;
  final Widget? trailing;

  const _EditorSection({
    super.key,
    required this.step,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  step,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
