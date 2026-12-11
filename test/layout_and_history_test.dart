import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bussines_intelligence/Controllers/studio_controller.dart';
import 'package:bussines_intelligence/Models/camera_mode.dart';
import 'package:bussines_intelligence/Models/history_model.dart';
import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/data/background_presets.dart';
import 'package:bussines_intelligence/data/frame_presets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('tujuh layout wajib tersedia dengan geometri valid', () {
    final layouts = FramePresets.defaults();
    final byId = {for (final layout in layouts) layout.id: layout};

    for (final id in [
      'strip-2',
      'strip-3',
      'strip-4',
      'grid-2x2',
      'hero-3',
      'polaroid-1',
      'postcard-landscape',
    ]) {
      expect(byId.containsKey(id), isTrue, reason: 'Layout $id hilang');
    }

    expect(byId['strip-2']!.slots, 2);
    expect(byId['strip-3']!.slots, 3);
    expect(byId['strip-4']!.slots, 4);
    expect(byId['grid-2x2']!.slots, 4);
    expect(byId['hero-3']!.slots, 3);
    expect(byId['hero-3']!.customSlots!.first.w, greaterThan(60));
    expect(byId['polaroid-1']!.showDateCaption, isTrue);
    expect(byId['postcard-landscape']!.aspectRatioValue, closeTo(1.5, 0.001));

    for (final layout in layouts) {
      for (final slot in layout.customSlots ?? const <CustomSlotBox>[]) {
        expect(slot.x + slot.w, lessThanOrEqualTo(100.0));
        expect(slot.y + slot.h, lessThanOrEqualTo(100.0));
        expect(slot.w, greaterThan(0));
        expect(slot.h, greaterThan(0));
      }
    }
  });

  test('parser rasio generik mendukung 3:2, 4:5, dan 16:9', () {
    expect(PhotoLayoutModel.parseAspectRatio('3:2'), closeTo(1.5, 0.001));
    expect(PhotoLayoutModel.parseAspectRatio('4:5'), closeTo(0.8, 0.001));
    expect(PhotoLayoutModel.parseAspectRatio('16:9'), closeTo(16 / 9, 0.001));
    expect(
      PhotoLayoutModel.parseAspectRatio('tidak-valid'),
      closeTo(2 / 3, 0.001),
    );
  });

  test('JSON history menyimpan mode, background, warna, dan durasi', () {
    final item = PhotoHistoryItem(
      id: 'hist-test',
      title: 'Sesi Test',
      timestamp: 'Hari ini',
      layoutId: 'hero-3',
      filterId: 'soft-peach',
      customFrameColor: const Color(0xFF123456),
      sticker: '✨',
      initialDurationSec: 900,
      cameraMode: CameraMode.withBackground,
      backgroundId: 'lilac-dream',
      photos: [
        CapturedShotData(
          poseIndex: 1,
          label: 'TEST',
          capturedAt: DateTime(2026, 11, 14),
        ),
      ],
    );

    final restored = PhotoHistoryItem.fromJson(
      jsonDecode(jsonEncode(item.toJson())) as Map<String, dynamic>,
    );

    expect(restored.id, item.id);
    expect(restored.layoutId, 'hero-3');
    expect(restored.customFrameColor.toARGB32(), 0xFF123456);
    expect(restored.initialDurationSec, 900);
    expect(restored.cameraMode, CameraMode.withBackground);
    expect(restored.backgroundId, 'lilac-dream');
    expect(restored.photos.single.capturedAt, DateTime(2026, 11, 14));
  });

  test('controller memilih layout, mode, dan background dengan aman', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final controller = StudioController();
    await controller.initialize();
    addTearDown(controller.dispose);

    expect(controller.isInitialized, isTrue);
    expect(controller.backgrounds.length, 8);
    expect(controller.isBackgroundModeSupported, isTrue);

    controller.selectLayout('hero-3');
    expect(controller.activeLayout.id, 'hero-3');

    expect(controller.selectCameraMode(CameraMode.withBackground), isTrue);
    expect(controller.cameraMode, CameraMode.withBackground);

    controller.selectBackground('hearts');
    expect(controller.selectedBackgroundId, 'hearts');
    expect(controller.activeBackground.assetPath, contains('bg-hearts.png'));
  });

  testWidgets('semua aset background lokal dapat dimuat', (tester) async {
    expect(BackgroundPresets.all.length, 8);
    for (final preset in BackgroundPresets.all) {
      final data = await rootBundle.load(preset.assetPath);
      expect(data.lengthInBytes, greaterThan(1000));
    }
  });
}
