import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/services/design_image_processor.dart';
import 'package:bussines_intelligence/services/slot_detector.dart';
import 'package:bussines_intelligence/views/layout_manager_view.dart';
import 'package:bussines_intelligence/main.dart';

Uint8List _framePng() {
  final image = img.Image(width: 120, height: 240, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(28, 28, 30));
  return Uint8List.fromList(img.encodePng(image));
}

const _detectedSlots = [
  SlotRect(x: 0.05, y: 0.03, w: 0.9, h: 0.2),
  SlotRect(x: 0.05, y: 0.26, w: 0.9, h: 0.2),
  SlotRect(x: 0.05, y: 0.49, w: 0.9, h: 0.2),
  SlotRect(x: 0.05, y: 0.72, w: 0.9, h: 0.2),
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

  testWidgets(
    'upload frame mendeteksi slot, menyimpan, dan mengaktifkan layout',
    (tester) async {
      final controller = await _newController();
      addTearDown(controller.dispose);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Uint8List? pickedBytes;
      await tester.pumpWidget(
        StudioControllerScope(
          controller: controller,
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(size: const Size(320, 640)),
              child: child!,
            ),
            home: Scaffold(
              body: LayoutManagerView(
                filePickerOverride: () async {
                  final bytes = _framePng();
                  pickedBytes = bytes;
                  return DesignUploadFile(name: 'frame-lucu.png', bytes: bytes);
                },
                detectorOverride: (bytes, sensitivity) async {
                  return const SlotDetectionResult(
                    slots: _detectedSlots,
                    layerMode: DesignLayerMode.overlay,
                    method: SlotDetectionMethod.alphaHoles,
                    isFallback: false,
                    hasTransparency: true,
                    imageWidth: 120,
                    imageHeight: 240,
                  );
                },
                imagePreparerOverride: (bytes, preserveAlpha) async {
                  final decoded = img.decodeImage(bytes)!;
                  return PreparedDesignImage(
                    bytes: bytes,
                    width: decoded.width,
                    height: decoded.height,
                    resized: false,
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat'));
      await tester.pumpAndSettle();

      final upload = find.byKey(const ValueKey('design-upload-button'));
      expect(upload, findsOneWidget);
      await tester.ensureVisible(upload);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(upload);
      await tester.pumpAndSettle();

      expect(pickedBytes, isNotNull);
      expect(controller.customLayouts.length, 1);
      final saved = controller.customLayouts.single;
      expect(saved.customSlots?.length, 4);
      expect(saved.designLayerMode, DesignLayerMode.overlay);
      expect(saved.canvasRatio, 'Asli');
      expect(saved.customAspectRatio, closeTo(0.5, 0.001));
      expect(saved.customSlots!.every((slot) => slot.radius == 0), isTrue);
      expect(controller.selectedLayoutId, saved.id);
      expect(find.textContaining('Terdeteksi 4 slot'), findsOneWidget);

      final restarted = await _newController();
      addTearDown(restarted.dispose);
      expect(restarted.customLayouts.length, 1);
      expect(restarted.customLayouts.single.id, saved.id);
      expect(restarted.selectedLayoutId, saved.id);
    },
  );
}
