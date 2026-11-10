import 'package:flutter/material.dart';
import 'models/user_model.dart';
import 'controllers/studio_controller.dart';
import 'views/auth_view.dart';
import 'views/shutter_transition_view.dart';
import 'views/main_shell_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SnapStudioMvcApp());
}

/// Root Widget Aplikasi SnapStudio Photobooth dengan Arsitektur MVC
class SnapStudioMvcApp extends StatefulWidget {
  const SnapStudioMvcApp({super.key});

  @override
  State<SnapStudioMvcApp> createState() => _SnapStudioMvcAppState();
}

class _SnapStudioMvcAppState extends State<SnapStudioMvcApp> {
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
        title: 'SnapStudio Photobooth (MVC)',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF090D16),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFD946EF), // Fuchsia 500
            secondary: Color(0xFF6366F1), // Indigo 500
            surface: Color(0xFF111827),
          ),
          useMaterial3: true,
          fontFamily: 'sans-serif',
        ),
        home: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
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
    final scope =
    context.dependOnInheritedWidgetOfExactType<StudioControllerScope>();
    assert(scope != null, 'StudioControllerScope tidak ditemukan di context');
    return scope!.notifier!;
  }
}