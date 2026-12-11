import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bussines_intelligence/main.dart';

void main() {
  const permissionChannel = MethodChannel(
    'flutter.baseflow.com/permissions/methods',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
          switch (call.method) {
            case 'checkPermissionStatus':
              return 0;
            case 'requestPermissions':
              return <int, int>{1: 4};
            case 'openAppSettings':
              return false;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null);
  });

  Future<void> pumpApp(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const BaroedakPhotoboothApp());
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> loginDemo(WidgetTester tester) async {
    final googleButton = find.text('Masuk cepat dengan Google');
    await tester.ensureVisible(googleButton);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(googleButton);
    await tester.pump();
    await tester.tap(find.text('Nadia Putri Pratama'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('auth screen renders studio branding and login form', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, const Size(1280, 900));

    expect(find.text('BAROEDAK'), findsOneWidget);
    expect(find.text('Selamat datang!'), findsOneWidget);
    expect(find.text('Masuk dengan Gmail'), findsOneWidget);
    expect(find.text('Google / Gmail'), findsOneWidget);
  });

  testWidgets('mode kamera dengan background menampilkan galeri background', (
    WidgetTester tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await pumpApp(tester, const Size(1280, 1000));
      await loginDemo(tester);

      final modeHeader = find.text('Mode Kamera');
      await tester.ensureVisible(modeHeader);
      await tester.pump(const Duration(milliseconds: 250));
      expect(modeHeader, findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('camera-mode-with-background')),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Pilih Background'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('background-option-pastel-pink')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('background-option-none')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('camera-mode-without-background')),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Pilih Background'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('frame gallery menampilkan dan memilih layout Hero 3', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, const Size(1280, 1000));
    await loginDemo(tester);

    final frameSelector = find.text('FRAME');
    await tester.ensureVisible(frameSelector);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(frameSelector);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Pilih Layout Foto'), findsOneWidget);
    final heroCard = find.byKey(const ValueKey('layout-card-hero-3'));
    expect(heroCard, findsOneWidget);
    expect(
      find.byKey(const ValueKey('layout-card-postcard-landscape')),
      findsOneWidget,
    );

    final heroLabel = find.text('Hero Spotlight');
    expect(heroLabel, findsOneWidget);
    await tester.ensureVisible(heroLabel);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(heroLabel);
    await tester.pumpAndSettle();
    expect(find.text('Pilih Layout Foto'), findsNothing);
    expect(find.text('Hero Spotlight'), findsWidgets);
  });

  testWidgets('frame picker menampilkan bagian Bawaan dan Layout Saya', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, const Size(390, 844));
    await loginDemo(tester);

    final frameSelector = find.text('FRAME');
    await tester.ensureVisible(frameSelector);
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(frameSelector);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Pilih Layout Foto'), findsOneWidget);
    expect(find.text('Bawaan'), findsOneWidget);
    expect(find.text('Layout Saya'), findsOneWidget);
    expect(find.text('Belum ada layout buatanmu'), findsOneWidget);
    expect(find.text('Buat layout'), findsWidgets);
    expect(find.byKey(const ValueKey('layout-card-strip-4')), findsOneWidget);
  });

  testWidgets('layout manager editor tampil di layar 320px tanpa overflow', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, const Size(320, 640));
    await loginDemo(tester);

    await tester.tap(find.text('Layout').last);
    await tester.pump();
    final createButton = find.text('Buat');
    expect(createButton, findsOneWidget);
    await tester.tap(createButton);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Buat Layout Baru'), findsOneWidget);
    expect(find.text('Slot Foto'), findsOneWidget);
    expect(find.text('Simpan Layout'), findsOneWidget);
  });

  for (final size in const [
    Size(320, 640),
    Size(390, 844),
    Size(768, 1024),
    Size(1440, 900),
  ]) {
    testWidgets('studio shell navigates all tabs at ${size.width.toInt()}px', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester, size);
      final wide = size.width >= 1000;
      await loginDemo(tester);

      expect(find.text('Baroedak'), findsWidgets);

      await tester.tap(find.text('Layout').last);
      await tester.pump();
      if (wide) expect(find.text('Layout Foto'), findsOneWidget);

      await tester.tap(find.text('Galeri').last);
      await tester.pump();
      if (wide) expect(find.text('Galeri Foto'), findsOneWidget);

      await tester.tap(find.text('Akun').last);
      await tester.pump();
      expect(find.text('Cara Pakai Studio'), findsOneWidget);
      if (!wide) {
        final nav = tester.widget<NavigationBar>(find.byType(NavigationBar));
        expect(nav.selectedIndex, 3);
      }

      final logoutButton = find.text('Logout');
      await tester.ensureVisible(logoutButton);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(logoutButton);
      await tester.pump();
      expect(find.text('Keluar dari studio?'), findsOneWidget);
      await tester.tap(find.text('Keluar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1400));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('BAROEDAK'), findsOneWidget);
    });
  }
}
