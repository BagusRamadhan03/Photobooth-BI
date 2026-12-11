import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bussines_intelligence/Controllers/studio_controller.dart';
import 'package:bussines_intelligence/Models/camera_mode.dart';
import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/data/background_presets.dart';
import 'package:bussines_intelligence/data/frame_presets.dart';
import 'package:bussines_intelligence/views/components/background_picker.dart';
import 'package:bussines_intelligence/views/components/camera_mode_selector.dart';

List<CustomSlotBox> _validSlots() => const [
  CustomSlotBox(id: 'slot-1', x: 8, y: 5, w: 84, h: 40, radius: 8),
  CustomSlotBox(id: 'slot-2', x: 8, y: 50, w: 84, h: 40, radius: 8),
];

Future<StudioController> _newController() async {
  final controller = StudioController();
  await controller.initialize();
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('pemilih mode kamera mengirim mode yang dipilih', (tester) async {
    CameraMode? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CameraModeSelector(
            value: CameraMode.withoutBackground,
            isBackgroundSupported: true,
            onChanged: (mode) => chosen = mode,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('camera-mode-with-background')));
    expect(chosen, CameraMode.withBackground);

    await tester.tap(
      find.byKey(const ValueKey('camera-mode-without-background')),
    );
    expect(chosen, CameraMode.withoutBackground);
  });

  testWidgets('picker background menampilkan 8 tema dan opsi tanpa BG', (
    tester,
  ) async {
    expect(BackgroundPresets.all.length, 8);
    String? chosen = 'belum-dipilih';
    var pickedNone = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BackgroundPicker(
              backgrounds: BackgroundPresets.all,
              selectedId: BackgroundPresets.all.first.id,
              onSelected: (id) {
                chosen = id;
                if (id == null) pickedNone = true;
              },
            ),
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('background-option-none')),
      findsOneWidget,
    );
    for (final preset in BackgroundPresets.all) {
      expect(
        find.byKey(ValueKey('background-option-${preset.id}')),
        findsOneWidget,
      );
    }

    await tester.tap(find.byKey(const ValueKey('background-option-hearts')));
    expect(chosen, 'hearts');

    await tester.tap(find.byKey(const ValueKey('background-option-none')));
    expect(pickedNone, isTrue);
  });

  test('layout bawaan P0 lengkap dan geometrinya valid', () {
    final layouts = FramePresets.defaults();
    final ids = layouts.map((layout) => layout.id).toSet();

    expect(
      ids.containsAll([
        'strip-2',
        'strip-3',
        'strip-4',
        'grid-2x2',
        'hero-3',
        'polaroid-1',
        'postcard-landscape',
      ]),
      isTrue,
    );

    for (final layout in layouts) {
      expect(layout.customSlots, isNotNull);
      expect(layout.slots, layout.customSlots!.length);
      for (final slot in layout.customSlots!) {
        expect(slot.x + slot.w, lessThanOrEqualTo(100.0));
        expect(slot.y + slot.h, lessThanOrEqualTo(100.0));
      }
    }
  });

  test('toJson/fromJson layout custom mempertahankan semua field', () {
    final original = PhotoLayoutModel(
      id: 'custom-test',
      name: 'Layout Test',
      slots: 2,
      cols: 1,
      frameColor: const Color(0xFF112233),
      textColor: const Color(0xFFEEDDCC),
      accentTag: 'Custom Layout',
      watermark: 'TEST WATERMARK',
      customDesignPresetTheme: 'cloud-strip',
      customDesignBytes: Uint8List.fromList([1, 2, 3, 4]),
      customAspectRatio: 0.75,
      designLayerMode: DesignLayerMode.overlay,
      canvasRatio: 'Asli',
      customSlots: _validSlots(),
      showDateCaption: true,
      isCustom: true,
    );

    final restored = PhotoLayoutModel.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
    );

    expect(restored.id, original.id);
    expect(restored.name, original.name);
    expect(restored.slots, 2);
    expect(restored.frameColor.toARGB32(), 0xFF112233);
    expect(restored.textColor.toARGB32(), 0xFFEEDDCC);
    expect(restored.customDesignBytes, [1, 2, 3, 4]);
    expect(restored.customAspectRatio, 0.75);
    expect(restored.designLayerMode, DesignLayerMode.overlay);
    expect(restored.canvasRatio, 'Asli');
    expect(restored.showDateCaption, isTrue);
    expect(restored.isCustom, isTrue);
    expect(restored.customSlots!.length, 2);
    expect(restored.customSlots!.first.x, 8);
    expect(restored.customSlots!.last.h, 40);
  });

  test('validasi layout custom menolak input tidak valid', () async {
    final controller = await _newController();
    addTearDown(controller.dispose);

    expect(
      controller.validateCustomLayout(name: '  ', slots: _validSlots()),
      contains('Nama'),
    );
    expect(
      controller.validateCustomLayout(name: 'Tes', slots: const []),
      contains('Minimal'),
    );

    final tooMany = List.generate(
      7,
      (index) =>
          CustomSlotBox(id: 'slot-$index', x: 1, y: index * 13.0, w: 20, h: 12),
    );
    expect(
      controller.validateCustomLayout(name: 'Tes', slots: tooMany),
      contains('Maksimal 6'),
    );

    expect(
      controller.validateCustomLayout(
        name: 'Tes',
        slots: const [CustomSlotBox(id: 'luar', x: 90, y: 10, w: 20, h: 20)],
      ),
      contains('keluar dari kanvas'),
    );

    expect(
      controller.validateCustomLayout(
        name: 'Tes',
        slots: const [
          CustomSlotBox(id: 'a', x: 10, y: 10, w: 50, h: 50),
          CustomSlotBox(id: 'b', x: 20, y: 20, w: 40, h: 40),
        ],
      ),
      contains('saling menimpa'),
    );

    expect(
      controller.validateCustomLayout(name: 'Tes', slots: _validSlots()),
      isNull,
    );
  });

  test('allLayouts menggabungkan preset dan custom serta auto-aktif', () async {
    final controller = await _newController();
    addTearDown(controller.dispose);
    final presetCount = controller.presetLayouts.length;

    final error = await controller.saveOrUpdateCustomLayout(
      name: 'My Layout',
      frameColor: const Color(0xFFFFF1F2),
      textColor: const Color(0xFF9F1239),
      watermark: 'CUSTOM',
      designLayerMode: DesignLayerMode.background,
      canvasRatio: '1:2',
      customSlots: _validSlots(),
    );

    expect(error, isNull);
    expect(controller.customLayouts.length, 1);
    expect(controller.allLayouts.length, presetCount + 1);
    expect(controller.allLayouts.first.isCustom, isFalse);
    expect(controller.allLayouts.last.isCustom, isTrue);
    expect(controller.activeLayout.name, 'My Layout');
    expect(controller.activeLayout.slots, 2);
  });

  test('layout custom bertahan setelah controller dibuat ulang', () async {
    final first = await _newController();
    final error = await first.saveOrUpdateCustomLayout(
      name: 'Persisten',
      frameColor: const Color(0xFFFFF1F2),
      textColor: const Color(0xFF9F1239),
      watermark: 'PERSIST',
      designLayerMode: DesignLayerMode.background,
      canvasRatio: '2:3',
      customAspectRatio: 1.0,
      customSlots: _validSlots(),
    );
    expect(error, isNull);
    final savedId = first.selectedLayoutId;
    first.dispose();

    final second = await _newController();
    addTearDown(second.dispose);

    expect(second.customLayouts.length, 1);
    expect(second.customLayouts.single.name, 'Persisten');
    expect(second.selectedLayoutId, savedId);
    expect(second.activeLayout.isCustom, isTrue);
    expect(second.activeLayout.customAspectRatio, 1.0);
  });

  test('hapus layout aktif kembali ke layout default', () async {
    final controller = await _newController();
    addTearDown(controller.dispose);

    await controller.saveOrUpdateCustomLayout(
      name: 'Akan Dihapus',
      frameColor: Colors.white,
      textColor: Colors.black,
      watermark: '',
      designLayerMode: DesignLayerMode.background,
      canvasRatio: '1:2',
      customSlots: _validSlots(),
    );
    final customId = controller.selectedLayoutId;
    expect(controller.activeLayout.id, customId);

    final error = await controller.deleteCustomLayout(customId);
    expect(error, isNull);
    expect(controller.customLayouts, isEmpty);
    expect(controller.selectedLayoutId, controller.defaultLayout.id);
    expect(controller.activeLayout.isCustom, isFalse);

    final deletePreset = await controller.deleteCustomLayout(
      controller.defaultLayout.id,
    );
    expect(deletePreset, isNotNull);
  });

  test('data custom rusak di SharedPreferences tidak membuat crash', () async {
    SharedPreferences.setMockInitialValues({
      'studio.customLayouts': '{bukan-json-valid',
      'studio.layoutId': 'custom-hilang',
    });

    final controller = await _newController();
    addTearDown(controller.dispose);

    expect(controller.isInitialized, isTrue);
    expect(controller.customLayouts, isEmpty);
    expect(controller.activeLayout.id, controller.defaultLayout.id);
  });
}
