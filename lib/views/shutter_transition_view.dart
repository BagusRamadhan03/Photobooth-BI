import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../main.dart';
import '../theme/app_colors.dart';
import 'components/ui_kit.dart';

class ShutterTransitionView extends StatefulWidget {
  final bool isEntering;

  const ShutterTransitionView({super.key, required this.isEntering});

  @override
  State<ShutterTransitionView> createState() => _ShutterTransitionViewState();
}

class _ShutterTransitionViewState extends State<ShutterTransitionView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final user = controller.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AmbientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return SizedBox(
                        width: 190,
                        height: 190,
                        child: CustomPaint(
                          painter: _AperturePainter(
                            progress: _controller.value,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  SoftCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        child: Column(
                          children: [
                            PillBadge(
                              icon: widget.isEntering
                                  ? Icons.lock_open_rounded
                                  : Icons.nightlight_round,
                              label: widget.isEntering
                                  ? 'AUTENTIKASI BERHASIL'
                                  : 'MENUTUP SESI STUDIO',
                              background: AppColors.surfaceMuted,
                              foreground: AppColors.primaryDeep,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              widget.isEntering
                                  ? 'Selamat datang,\n${user.name.split(' ').first}!'
                                  : 'Sampai jumpa,\n${user.name.split(' ').first}!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 30,
                                height: 1.15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.isEntering
                                  ? 'Menyiapkan kamera, filter pastel, dan ${controller.allLayouts.length} frame studio untukmu.'
                                  : 'Menyimpan momen dan mengamankan sesi akunmu.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.6,
                                color: AppColors.inkSoft,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.verified_user_rounded,
                                    size: 15,
                                    color: AppColors.mintDeep,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Terhubung via ${user.method}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.inkSoft,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 420.ms, delay: 120.ms)
                      .slideY(begin: 0.06, end: 0),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AperturePainter extends CustomPainter {
  final double progress;

  const _AperturePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    final ringRect = Rect.fromCircle(center: center, radius: radius);

    final glowPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x33FB7185), Color(0x11A78BFA), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.25));
    canvas.drawCircle(center, radius * 1.2, glowPaint);

    canvas.drawCircle(center, radius, Paint()..color = AppColors.surface);

    final clip = Path()..addOval(ringRect);
    canvas.save();
    canvas.clipPath(clip);

    final rotation = progress * math.pi / 3;
    const bladeCount = 6;
    final palette = [
      const Color(0xFFFFE4E6),
      const Color(0xFFFCE7F3),
      const Color(0xFFEDE9FE),
      const Color(0xFFE0F2FE),
      const Color(0xFFCCFBF1),
      const Color(0xFFFFEDD5),
    ];

    for (int i = 0; i < bladeCount; i++) {
      final baseAngle = rotation + (i * 2 * math.pi / bladeCount);
      final spread = math.pi / 3;

      final path = Path();
      path.moveTo(center.dx, center.dy);
      path.quadraticBezierTo(
        center.dx + radius * 0.55 * math.cos(baseAngle - spread * 0.45),
        center.dy + radius * 0.55 * math.sin(baseAngle - spread * 0.45),
        center.dx + radius * 1.05 * math.cos(baseAngle - spread * 0.3),
        center.dy + radius * 1.05 * math.sin(baseAngle - spread * 0.3),
      );
      path.quadraticBezierTo(
        center.dx + radius * 1.1 * math.cos(baseAngle + spread * 0.18),
        center.dy + radius * 1.1 * math.sin(baseAngle + spread * 0.18),
        center.dx + radius * 0.35 * math.cos(baseAngle + spread * 0.32),
        center.dy + radius * 0.35 * math.sin(baseAngle + spread * 0.32),
      );
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..color = palette[i % palette.length]
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    canvas.restore();

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    canvas.drawCircle(
      center,
      radius + 5,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final innerCircle = Paint()..color = AppColors.surface;
    canvas.drawCircle(center, radius * 0.16, innerCircle);
    canvas.drawCircle(
      center,
      radius * 0.16,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _AperturePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
