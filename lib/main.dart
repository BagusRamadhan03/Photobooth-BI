import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:bussines_intelligence/Models/user_model.dart';

import 'Controllers/studio_controller.dart';
import 'theme/app_theme.dart';

export 'Controllers/studio_controller.dart';
import 'views/app_error_view.dart';
import 'views/auth_view.dart';
import 'views/bootstrap_loading_view.dart';
import 'views/main_shell_view.dart';
import 'views/shutter_transition_view.dart';

void main() {
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();
      debugPrint('[Boot] Baroedak Photobooth mulai dijalankan.');

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        debugPrint(
          '[Boot] FlutterError: ${details.exceptionAsString()}\n'
          '${details.stack ?? ''}',
        );
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        debugPrint('[Boot] Uncaught platform error: $error\n$stack');
        return true;
      };

      ErrorWidget.builder = (details) {
        return AppErrorView(
          message: 'Terjadi kendala saat menampilkan studio. Data sesi kamu tetap aman.',
          details: details.exceptionAsString(),
          onRetry: () {
            debugPrint('[Boot] Merestart root widget setelah error render.');
            _runAppSafely();
          },
        );
      };

      _runAppSafely();
    },
    (error, stack) {
      debugPrint('[Boot] Zona error tertangkap: $error\n$stack');
    },
  );
}

void _runAppSafely() {
  try {
    runApp(const BaroedakPhotoboothApp());
    debugPrint('[Boot] Root widget berhasil dipasang.');
  } catch (error, stack) {
    debugPrint('[Boot] Gagal memasang root widget: $error\n$stack');
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: AppErrorView(
          message: 'Aplikasi gagal memulai. Tekan tombol di bawah untuk mencoba lagi.',
          details: error.toString(),
          onRetry: _runAppSafely,
        ),
      ),
    );
  }
}

/// Root Widget Aplikasi Baroedak Photobooth dengan Arsitektur MVC
class BaroedakPhotoboothApp extends StatefulWidget {
  const BaroedakPhotoboothApp({super.key});

  @override
  State<BaroedakPhotoboothApp> createState() => _BaroedakPhotoboothAppState();
}

class _BaroedakPhotoboothAppState extends State<BaroedakPhotoboothApp> {
  late final StudioController _controller;

  @override
  void initState() {
    super.initState();
    _controller = StudioController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StudioControllerScope(
      controller: _controller,
      child: MaterialApp(
        title: 'Baroedak Photobooth',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
            PointerDeviceKind.stylus,
          },
        ),
        themeMode: ThemeMode.light,
        theme: AppTheme.light,
        home: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            if (!_controller.isInitialized) {
              return const BootstrapLoadingView();
            }
            switch (_controller.authStatus) {
              case AuthStatus.unauthenticated:
                return const AuthView();
              case AuthStatus.transitioningIn:
                return const ShutterTransitionView(isEntering: true);
              case AuthStatus.transitioningOut:
                return const ShutterTransitionView(isEntering: false);
              case AuthStatus.authenticated:
                return const MainShellView();
            }
          },
        ),
      ),
    );
  }
}

/// InheritedNotifier untuk menghubungkan [StudioController] ke seluruh lapisan View (MVC)
class StudioControllerScope extends InheritedNotifier<StudioController> {
  const StudioControllerScope({
    super.key,
    required StudioController controller,
    required super.child,
  }) : super(notifier: controller);

  static StudioController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<StudioControllerScope>();
    assert(scope != null, 'StudioControllerScope tidak ditemukan di context');
    return scope!.notifier!;
  }
}
