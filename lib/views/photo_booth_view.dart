import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../Models/camera_mode.dart';
import '../main.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'components/background_picker.dart';
import 'components/camera_mode_selector.dart';
import 'components/effect_studio_sheet.dart';
import 'components/frame_picker_sheet.dart';
import 'components/photo_strip_renderer.dart';
import 'components/ui_kit.dart';

class PhotoBoothView extends StatefulWidget {
  const PhotoBoothView({super.key});

  @override
  State<PhotoBoothView> createState() => _PhotoBoothViewState();
}

class _PhotoBoothViewState extends State<PhotoBoothView>
    with WidgetsBindingObserver {
  CameraController? _cam;
  bool _camEnabled = true;
  bool _camInitializing = false;
  bool _cameraPermissionPermanentlyDenied = false;
  String? _camError;
  StudioController? _studio;
  final GlobalKey _liveStripBoundaryKey = GlobalKey();
  bool _isSavingLiveStrip = false;
  bool _showGrid = false;

  bool get _camReady => _cam != null && _cam!.value.isInitialized;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final studio = StudioControllerScope.of(context);
    if (!identical(studio, _studio)) {
      _studio?.removeListener(_onStudioChanged);
      if (_studio?.cameraCaptureHandler == _captureFrame) {
        _studio?.cameraCaptureHandler = null;
      }
      _studio = studio;
      _studio!.cameraCaptureHandler = _captureFrame;
      _studio!.addListener(_onStudioChanged);
    }
  }

  void _onStudioChanged() {
    final notice = _studio?.consumePersistenceNotice();
    if (notice == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showMessage(notice);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb || !_camEnabled) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed && _cam == null) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _studio?.removeListener(_onStudioChanged);
    if (_studio?.cameraCaptureHandler == _captureFrame) {
      _studio?.cameraCaptureHandler = null;
    }
    _cam?.dispose();
    super.dispose();
  }

  Future<bool> _ensureCameraPermission() async {
    if (kIsWeb) return true;
    try {
      var status = await Permission.camera.status.timeout(
        const Duration(seconds: 5),
      );
      if (!status.isGranted) {
        status = await Permission.camera.request().timeout(
          const Duration(seconds: 20),
        );
      }
      _cameraPermissionPermanentlyDenied =
          status.isPermanentlyDenied || status.isRestricted;
      if (!status.isGranted) {
        debugPrint('[Camera] Izin kamera ditolak: $status');
        return false;
      }
      return true;
    } catch (error) {
      // Platform channel bisa tidak tersedia di test/desktop. Biarkan plugin
      // kamera yang menampilkan error aslinya.
      debugPrint('[Camera] Cek izin dilewati: $error');
      return true;
    }
  }

  Future<void> _initCamera() async {
    if (_camInitializing) return;
    setState(() {
      _camInitializing = true;
      _camError = null;
    });
    CameraController? pending;
    try {
      final allowed = await _ensureCameraPermission();
      if (!allowed) {
        if (mounted) {
          setState(() {
            _camError = _cameraPermissionPermanentlyDenied
                ? 'Izin kamera diblokir permanen. Buka Setelan aplikasi untuk mengizinkannya.'
                : 'Izin kamera diperlukan untuk memotret. Tekan Coba Lagi lalu pilih Izinkan.';
          });
        }
        return;
      }

      final cameras = await availableCameras().timeout(
        const Duration(seconds: 8),
      );
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'Kamera tidak ditemukan.');
      }
      final selected = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      pending = CameraController(
        selected,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await pending.initialize().timeout(const Duration(seconds: 12));
      if (!mounted || !_camEnabled) {
        await pending.dispose();
        pending = null;
        return;
      }
      setState(() => _cam = pending);
      pending = null;
    } on CameraException catch (e) {
      if (mounted) {
        setState(() => _camError = e.description ?? e.code);
      }
    } on TimeoutException {
      if (mounted) {
        setState(
          () => _camError = 'Kamera terlalu lama merespons. Tutup aplikasi lain lalu coba lagi.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _camError = e.toString());
    } finally {
      if (pending != null) {
        try {
          await pending.dispose();
        } catch (_) {}
      }
      if (mounted) setState(() => _camInitializing = false);
    }
  }

  Future<void> _openSystemSettings() async {
    try {
      await openAppSettings();
    } catch (error) {
      _showMessage('Tidak bisa membuka Setelan: $error');
    }
  }

  Future<void> _disposeCamera() async {
    final cam = _cam;
    if (mounted) setState(() => _cam = null);
    await cam?.dispose();
  }

  Future<void> _toggleCamera() async {
    if (_camEnabled) {
      setState(() => _camEnabled = false);
      await _disposeCamera();
    } else {
      setState(() => _camEnabled = true);
      await _initCamera();
    }
  }

  Future<Uint8List?> _captureFrame() async {
    final cam = _cam;
    if (cam == null || !cam.value.isInitialized || cam.value.isTakingPicture) {
      return null;
    }
    try {
      final file = await cam.takePicture().timeout(const Duration(seconds: 10));
      return await file.readAsBytes();
    } on CameraException catch (error) {
      debugPrint('[Camera] Gagal mengambil foto: ${error.description}');
      return null;
    } catch (error) {
      debugPrint('[Camera] Gagal mengambil foto: $error');
      return null;
    }
  }

  Future<void> _saveLiveStripToFolder(StudioController controller) async {
    if (_isSavingLiveStrip) return;
    if (controller.capturedSlots.isEmpty) {
      _showMessage('Ambil minimal 1 foto sebelum menyimpan cetakan.');
      return;
    }
    setState(() => _isSavingLiveStrip = true);
    try {
      final result = await PhotoStripRenderer.captureAndSaveStripToFolder(
        boundaryKey: _liveStripBoundaryKey,
        baseFileName: controller.activeLayout.name,
      );
      if (!mounted) return;
      if (!result.completed) {
        _showMessage('Export dibatalkan. Cetakan tidak tersimpan.');
      } else if (result.isWebDownload) {
        _showMessage('Cetakan PNG berhasil diunduh. Cek folder Download.');
      } else {
        _showMessage('Cetakan berhasil disimpan ke folder.');
      }
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan cetakan: $e');
    } finally {
      if (mounted) setState(() => _isSavingLiveStrip = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildCameraPreview(CameraController cam) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxW = constraints.maxWidth;
        final boxH = constraints.maxHeight;
        final portrait =
            !kIsWeb &&
            MediaQuery.orientationOf(context) == Orientation.portrait;
        final ar = portrait ? 1 / cam.value.aspectRatio : cam.value.aspectRatio;
        double w = boxW;
        double h = boxW / ar;
        if (h < boxH) {
          h = boxH;
          w = boxH * ar;
        }
        return ClipRect(
          child: OverflowBox(
            minWidth: w,
            maxWidth: w,
            minHeight: h,
            maxHeight: h,
            child: CameraPreview(cam),
          ),
        );
      },
    );
  }

  Widget _buildViewfinderContent(StudioController controller) {
    if (_camReady) {
      final preview = _buildCameraPreview(_cam!);
      return kIsWeb
          ? preview
          : ColorFiltered(
              colorFilter: ColorFilter.matrix(
                controller.currentActiveColorMatrix,
              ),
              child: preview,
            );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        ColorFiltered(
          colorFilter: ColorFilter.matrix(controller.currentActiveColorMatrix),
          child: SimulatedStudioPoseArtwork(
            poseIndex: controller.simulatedPoseIndex,
            label: 'LIVE PREVIEW • POSE #${controller.simulatedPoseIndex + 1}',
          ),
        ),
        if (_camEnabled && (_camInitializing || _camError != null))
          Center(
            child: Container(
              margin: const EdgeInsets.all(18),
              padding: const EdgeInsets.all(16),
              constraints: const BoxConstraints(maxWidth: 330),
              decoration: BoxDecoration(
                color: AppColors.dark.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: _camInitializing
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            'Mengaktifkan kamera...',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Kamera tidak bisa diakses',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _camError ?? 'Izinkan akses kamera lalu coba lagi.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white70,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              FilledButton(
                                onPressed: _initCamera,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.ink,
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('Coba Lagi'),
                              ),
                              if (_cameraPermissionPermanentlyDenied)
                                TextButton(
                                  onPressed: _openSystemSettings,
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  child: const Text('Buka Setelan'),
                                ),
                              TextButton(
                                onPressed: () async {
                                  setState(() => _camEnabled = false);
                                  await _disposeCamera();
                                },
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('Pakai Simulasi'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        if (!_camEnabled)
          Positioned(
            left: 12,
            right: 12,
            bottom: 52,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.dark.withValues(alpha: 0.62),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: Text(
                      'Mode simulasi aktif. Kamera dimatikan.',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      setState(() => _camEnabled = true);
                      await _initCamera();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Aktifkan'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _openFramePicker(StudioController controller) {
    showSoftSheet(context: context, builder: (_) => const FramePickerSheet());
  }

  void _openEffectStudio(StudioController controller) {
    showSoftSheet(context: context, builder: (_) => const EffectStudioSheet());
  }

  void _openSessionSettings(StudioController controller) {
    showSoftSheet(
      context: context,
      builder: (ctx) {
        final c = StudioControllerScope.of(ctx);
        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title: 'Pengaturan Sesi',
                subtitle: 'Atur jeda jepret dan durasi sesi foto.',
                trailing: IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Jeda Jepret',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [3, 5, 10].map((sec) {
                  return ChoiceChip(
                    label: Text('${sec}s'),
                    selected: c.shotIntervalSec == sec,
                    onSelected: (_) => c.setShotInterval(sec),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              const Text(
                'Durasi Sesi',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ...[5, 10, 15].map((min) {
                    return ChoiceChip(
                      label: Text('$min menit'),
                      selected: c.sessionDurationMin == min,
                      onSelected: (_) => c.setSessionDuration(min),
                    );
                  }),
                  ChoiceChip(
                    label: const Text('Tanpa Batas'),
                    selected: c.sessionUnlimited,
                    onSelected: (_) => c.setSessionDuration(0),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                c.sessionUnlimited
                    ? 'Sesi demo tanpa batas waktu. Cocok untuk presentasi.'
                    : 'Ketuk timer di header untuk menambah 5 menit kapan saja.',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.inkFaint,
                ),
              ),
              const SizedBox(height: 22),
              GradientButton(
                label: 'Simpan Pengaturan',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildViewfinder(StudioController controller) {
    final activeFilter = controller.activeFilter;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: AppColors.dark),
            _buildViewfinderContent(controller),
            if (activeFilter.overlayTint != Colors.transparent)
              Container(color: activeFilter.overlayTint),
            PhotoFinishOverlay(
              grain: controller.grainEnabled,
              vignette: controller.vignetteEnabled,
              lightLeak: controller.lightLeakEnabled,
            ),
            if (_showGrid)
              IgnorePointer(
                child: CustomPaint(painter: const _GridViewPainter()),
              ),
            IgnorePointer(
              child: CustomPaint(painter: const _ViewfinderCornerPainter()),
            ),
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PillBadge(
                    icon: Icons.dashboard_customize_rounded,
                    label:
                        '${controller.activeLayout.name} • ${controller.capturedSlots.length}/${controller.activeLayout.slots}',
                    background: Colors.white.withValues(alpha: 0.92),
                    foreground: AppColors.ink,
                  ),
                  PillBadge(
                    icon: Icons.auto_awesome_rounded,
                    label: activeFilter.name,
                    background: Colors.white.withValues(alpha: 0.92),
                    foreground: AppColors.primaryDeep,
                  ),
                  if (controller.isBackgroundModeActive)
                    PillBadge(
                      icon: Icons.wallpaper_rounded,
                      label: controller.activeBackground.name,
                      background: AppColors.lavender.withValues(alpha: 0.92),
                      foreground: Colors.white,
                    ),
                  PillBadge(
                    icon: controller.cameraMode.icon,
                    label: controller.cameraMode.shortLabel,
                    background: controller.isBackgroundModeActive
                        ? AppColors.primary.withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.92),
                    foreground: controller.isBackgroundModeActive
                        ? Colors.white
                        : AppColors.inkSoft,
                  ),
                  PillBadge(
                    icon: _camReady
                        ? Icons.videocam_rounded
                        : Icons.auto_awesome_rounded,
                    label: _camReady ? 'Kamera Live' : 'Simulasi',
                    background: _camReady
                        ? AppColors.mintDeep.withValues(alpha: 0.92)
                        : Colors.white.withValues(alpha: 0.92),
                    foreground: _camReady ? Colors.white : AppColors.inkSoft,
                  ),
                ],
              ),
            ),
            if (kIsWeb && _camReady)
              Positioned(
                left: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dark.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: const Text(
                    'Effect tampil di hasil foto',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: 10,
              right: 10,
              child: Row(
                children: [
                  if (!_camReady)
                    _ViewfinderAction(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Ganti pose simulasi',
                      onTap: controller.cycleSimulatedPose,
                    ),
                  if (!_camReady) const SizedBox(width: 6),
                  _ViewfinderAction(
                    icon: _showGrid
                        ? Icons.grid_on_rounded
                        : Icons.grid_off_rounded,
                    tooltip: 'Grid bantu komposisi',
                    onTap: () => setState(() => _showGrid = !_showGrid),
                  ),
                ],
              ),
            ),
            if (controller.isProcessingBackground)
              Container(
                color: AppColors.dark.withValues(alpha: 0.62),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'MEMISAHKAN OBJEK & BACKGROUND...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ML Kit memproses ${controller.activeBackground.name}',
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            if (controller.countdownNumber != null)
              Container(
                color: AppColors.dark.withValues(alpha: 0.55),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      key: ValueKey(controller.countdownNumber),
                      tween: Tween(begin: 0.75, end: 1),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      builder: (context, scale, child) {
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Container(
                        width: 118,
                        height: 118,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.12),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${controller.countdownNumber}',
                          style: const TextStyle(
                            fontSize: 62,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      controller.retakingSlotIndex != null
                          ? 'FOTO ULANG SLOT #${controller.retakingSlotIndex! + 1} • SIAPKAN POSE'
                          : 'SIAPKAN POSE TERBAIKMU',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: controller.cancelCapture,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 16),
                      label: const Text('Batalkan Sesi'),
                    ),
                  ],
                ),
              ),
            if (controller.flashEffect)
              ColoredBox(color: Colors.white.withValues(alpha: 0.92)),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectorTiles(StudioController controller) {
    return Row(
      children: [
        Expanded(
          child: _SelectorTile(
            eyebrow: 'Frame',
            value: controller.activeLayout.name,
            icon: Icons.dashboard_customize_rounded,
            accent: AppColors.lavender,
            preview: SizedBox(
              width: 34,
              height: 46,
              child: PhotoStripRenderer(
                layout: controller.activeLayout,
                filter: controller.activeFilter,
                photos: controller.capturedSlots.isNotEmpty
                    ? controller.capturedSlots
                    : StudioController.defaultSampleShots,
                compact: true,
                frameColorOverride: controller.activeLayout.frameColor,
              ),
            ),
            onTap: () => _openFramePicker(controller),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SelectorTile(
            eyebrow: 'Effect',
            value: controller.activeFilter.name,
            icon: Icons.auto_awesome_rounded,
            accent: AppColors.primary,
            preview: ClipOval(
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColorFiltered(
                      colorFilter: ColorFilter.matrix(
                        controller.currentActiveColorMatrix,
                      ),
                      child: const SimulatedStudioPoseArtwork(
                        poseIndex: 1,
                        label: '',
                        compact: true,
                      ),
                    ),
                    if (controller.activeFilter.overlayTint !=
                        Colors.transparent)
                      Container(color: controller.activeFilter.overlayTint),
                  ],
                ),
              ),
            ),
            onTap: () => _openEffectStudio(controller),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickFilters(StudioController controller) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: controller.filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final filter = controller.filters[index];
          final selected = filter.id == controller.selectedFilterId;
          return ChoiceChip(
            label: Text(filter.name),
            selected: selected,
            onSelected: (_) => controller.selectFilter(filter.id),
            visualDensity: VisualDensity.compact,
          );
        },
      ),
    );
  }

  Widget _buildStudioPanel(StudioController controller) {
    final layout = controller.activeLayout;
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        const Text(
                          'Live Studio',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppColors.ink,
                          ),
                        ),
                        PillBadge(
                          label:
                              '${controller.capturedSlots.length}/${layout.slots} foto',
                          icon: Icons.bolt_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Pilih frame & effect, lalu tekan shutter untuk mulai.',
                      style: TextStyle(fontSize: 11, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: _camEnabled ? 'Matikan kamera' : 'Aktifkan kamera',
                onPressed: controller.isCaptureBusy
                    ? null
                    : (_camEnabled && !_camReady)
                    ? _initCamera
                    : _toggleCamera,
                icon: Icon(
                  _camReady
                      ? Icons.videocam_rounded
                      : Icons.videocam_off_rounded,
                  size: 19,
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: 'Pengaturan sesi',
                onPressed: () => _openSessionSettings(controller),
                icon: const Icon(Icons.tune_rounded, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 12),
          CameraModeSelector(
            value: controller.cameraMode,
            isBackgroundSupported: controller.isBackgroundModeSupported,
            onChanged: (mode) => controller.selectCameraMode(mode),
          ),
          if (controller.isBackgroundModeActive) ...[
            const SizedBox(height: 10),
            BackgroundPicker(
              backgrounds: controller.backgrounds,
              selectedId: controller.selectedBackgroundId,
              onSelected: (id) {
                if (id == null) {
                  controller.selectCameraMode(CameraMode.withoutBackground);
                } else {
                  controller.selectBackground(id);
                }
              },
            ),
          ],
          const SizedBox(height: 12),
          _buildViewfinder(controller),
          const SizedBox(height: 14),
          _buildSelectorTiles(controller),
          const SizedBox(height: 10),
          _buildQuickFilters(controller),
          const SizedBox(height: 16),
          Center(
            child: ShutterButton(
              onPressed: controller.isCaptureBusy || controller.sessionExpired
                  ? null
                  : () {
                      controller.startAutoPhotoSession(() {
                        _showMessage(
                          'Sesi foto selesai. Strip siap disimpan ke galeri.',
                        );
                      });
                    },
              busy: controller.isCaptureBusy,
              label: controller.isProcessingBackground
                  ? 'Memproses background...'
                  : controller.isAutoCapturing
                  ? 'Sedang memotret...'
                  : controller.sessionExpired
                  ? 'Waktu habis • ketuk timer di atas'
                  : 'Tekan untuk sesi ${layout.slots} cut',
            ),
          ),
          if (!controller.sessionExpired &&
              MediaQuery.sizeOf(context).width >= 900) ...[
            const SizedBox(height: 6),
            const Text(
              'Tips: tekan Spasi untuk mulai sesi.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 9.5, color: AppColors.inkFaint),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      controller.isCaptureBusy || controller.sessionExpired
                      ? null
                      : controller.takeSingleManualShot,
                  icon: const Icon(Icons.camera_outlined, size: 17),
                  label: const Text('Jepret Manual'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      controller.isCaptureBusy ||
                          controller.capturedSlots.isEmpty
                      ? null
                      : controller.clearCapturedSlots,
                  icon: const Icon(Icons.delete_outline_rounded, size: 17),
                  label: const Text('Hapus Jepretan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSlotProgress(StudioController controller) {
    final layout = controller.activeLayout;
    final total = layout.slots;
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: List.generate(total, (index) {
        final filled = index < controller.capturedSlots.length;
        final retaking = controller.retakingSlotIndex == index;
        return Tooltip(
          message: filled
              ? 'Tap untuk foto ulang slot ${index + 1}'
              : 'Slot ${index + 1} belum terisi',
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: filled && !controller.isCaptureBusy
                ? () {
                    controller.retakeSpecificSlot(index);
                  }
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: retaking
                    ? AppColors.peach.withValues(alpha: 0.3)
                    : filled
                    ? AppColors.surfaceMuted
                    : AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: retaking
                      ? AppColors.peach
                      : filled
                      ? AppColors.primary
                      : AppColors.border,
                  width: filled ? 1.5 : 1,
                ),
              ),
              child: Text(
                retaking ? '…' : '${index + 1}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: filled ? AppColors.primaryDeep : AppColors.inkFaint,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStripPanel(StudioController controller) {
    final layout = controller.activeLayout;
    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Live Strip',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Hasil cetakan mengikuti frame & effect.',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Reset semua jepretan',
                onPressed:
                    controller.isCaptureBusy || controller.capturedSlots.isEmpty
                    ? null
                    : controller.clearCapturedSlots,
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 430,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: RepaintBoundary(
              key: _liveStripBoundaryKey,
              child: PhotoStripRenderer(
                layout: layout,
                filter: controller.activeFilter,
                customColorMatrix: controller.currentActiveColorMatrix,
                photos: controller.capturedSlots,
                stickerSymbol: controller.selectedSticker,
                grainEnabled: controller.grainEnabled,
                vignetteEnabled: controller.vignetteEnabled,
                lightLeakEnabled: controller.lightLeakEnabled,
                timestampEnabled: controller.timestampEnabled,
                onSlotTap: controller.isCaptureBusy
                    ? null
                    : (slotIdx) {
                        controller.retakeSpecificSlot(slotIdx);
                      },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Slot foto',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Tap nomor untuk retake',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: AppColors.inkFaint.withValues(alpha: 0.9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildSlotProgress(controller),
          const SizedBox(height: 18),
          GradientButton(
            label: 'Simpan ke Galeri',
            icon: Icons.check_circle_rounded,
            gradient: const LinearGradient(
              colors: [AppColors.mintDeep, AppColors.sky],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onPressed:
                controller.isCaptureBusy || controller.capturedSlots.isEmpty
                ? null
                : () {
                    final ok = controller.saveCurrentSessionToHistory();
                    if (!ok) {
                      _showMessage('Ambil minimal 1 foto sebelum menyimpan.');
                    } else {
                      _showMessage('Sesi berhasil disimpan ke galeri.');
                    }
                  },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed:
                _isSavingLiveStrip ||
                    controller.isCaptureBusy ||
                    controller.capturedSlots.isEmpty
                ? null
                : () => _saveLiveStripToFolder(controller),
            icon: const Icon(Icons.folder_open_rounded, size: 18),
            label: Text(
              _isSavingLiveStrip ? 'Menyiapkan PNG...' : 'Export PNG ke Folder',
            ),
          ),
        ],
      ),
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 1020;
              final studio = _buildStudioPanel(controller);
              final strip = _buildStripPanel(controller);
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: studio),
                    const SizedBox(width: 18),
                    SizedBox(width: 380, child: strip),
                  ],
                );
              }
              return Column(
                children: [studio, const SizedBox(height: 16), strip],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SelectorTile extends StatelessWidget {
  final String eyebrow;
  final String value;
  final IconData icon;
  final Color accent;
  final Widget preview;
  final VoidCallback onTap;

  const _SelectorTile({
    required this.eyebrow,
    required this.value,
    required this.icon,
    required this.accent,
    required this.preview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: preview,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 11, color: accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          eyebrow.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.unfold_more_rounded,
              size: 16,
              color: AppColors.inkFaint,
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewfinderAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ViewfinderAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _GridViewPainter extends CustomPainter {
  const _GridViewPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1;
    for (int i = 1; i <= 2; i++) {
      final dx = size.width * i / 3;
      final dy = size.height * i / 3;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), paint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridViewPainter oldDelegate) => false;
}

class _ViewfinderCornerPainter extends CustomPainter {
  const _ViewfinderCornerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    const inset = 14.0;
    const length = 22.0;
    final path = Path()
      ..moveTo(inset, inset + length)
      ..lineTo(inset, inset)
      ..lineTo(inset + length, inset)
      ..moveTo(size.width - inset - length, inset)
      ..lineTo(size.width - inset, inset)
      ..lineTo(size.width - inset, inset + length)
      ..moveTo(inset, size.height - inset - length)
      ..lineTo(inset, size.height - inset)
      ..lineTo(inset + length, size.height - inset)
      ..moveTo(size.width - inset - length, size.height - inset)
      ..lineTo(size.width - inset, size.height - inset)
      ..lineTo(size.width - inset, size.height - inset - length);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ViewfinderCornerPainter oldDelegate) => false;
}
