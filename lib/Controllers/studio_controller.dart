import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bussines_intelligence/Models/background_model.dart';
import 'package:bussines_intelligence/Models/camera_mode.dart';
import 'package:bussines_intelligence/Models/filter_model.dart';
import 'package:bussines_intelligence/Models/history_model.dart';
import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/Models/user_model.dart';
import 'package:bussines_intelligence/data/background_presets.dart';
import 'package:bussines_intelligence/data/frame_presets.dart';
import 'package:bussines_intelligence/services/background_compositor.dart';
import 'package:bussines_intelligence/services/background_segmentation.dart';

/// Controller Utama (MVC) yang mengelola seluruh state dan logika bisnis aplikasi
class StudioController extends ChangeNotifier {
  // ==========================================
  // 1. STATE AUTENTIKASI & PENGGUNA
  // ==========================================
  AuthStatus authStatus = AuthStatus.unauthenticated;
  UserProfile currentUser = const UserProfile(
    name: 'Nadia Putri Pratama',
    method: 'Google Account (Gmail)',
    identifier: 'nadiaputri.studio@gmail.com',
    phoneBackup: '+62 812-8899-4421',
    avatarInitials: 'NP',
    tier: 'SnapStudio Pro Member',
    joinDate: '10 Nov 2026',
  );

  final List<UserProfile> mockGoogleAccounts = const [
    UserProfile(
      name: 'Nadia Putri Pratama',
      method: 'Google Account (Gmail)',
      identifier: 'nadiaputri.studio@gmail.com',
      phoneBackup: '+62 812-8899-4421',
      avatarInitials: 'NP',
      tier: 'SnapStudio Pro Member',
      joinDate: '10 Nov 2026',
    ),
    UserProfile(
      name: 'Reza Mahendra',
      method: 'Google Account (Gmail)',
      identifier: 'rezamahendra.creative@gmail.com',
      phoneBackup: '+62 813-7766-5544',
      avatarInitials: 'RM',
      tier: 'VIP Creator Pass',
      joinDate: '10 Nov 2026',
    ),
    UserProfile(
      name: 'Alya Zahra',
      method: 'Google Account (Gmail)',
      identifier: 'alyazahra.id@gmail.com',
      phoneBackup: '+62 811-2233-4455',
      avatarInitials: 'AZ',
      tier: 'Member Reguler',
      joinDate: '10 Nov 2026',
    ),
  ];

  // ==========================================
  // 2. STATE NAVIGASI & DURASI SESI
  // ==========================================
  int activeTabIndex = 0; // 0: Foto, 1: Filter, 2: Layout, 3: History, 4: Akun
  int shotIntervalSec = 3; // 3s, 5s, 10s
  int sessionDurationMin = 10; // 5m, 10m, 15m
  int sessionRemainingSec = 600;
  bool sessionUnlimited = false;
  bool get sessionExpired => !sessionUnlimited && sessionRemainingSec <= 0;
  bool grainEnabled = false;
  bool vignetteEnabled = false;
  bool lightLeakEnabled = false;
  bool timestampEnabled = true;
  int? retakingSlotIndex;
  static List<CapturedShotData> defaultSampleShots = [
    CapturedShotData(
      poseIndex: 0,
      label: 'POSE 1',
      capturedAt: DateTime.now().subtract(Duration(minutes: 1)),
    ),
    CapturedShotData(
      poseIndex: 1,
      label: 'POSE 2',
      capturedAt: DateTime.now().subtract(Duration(minutes: 2)),
    ),
    CapturedShotData(
      poseIndex: 2,
      label: 'POSE 3',
      capturedAt: DateTime.now().subtract(Duration(minutes: 3)),
    ),
  ];
  Timer? _sessionTimer;
  Future<Uint8List?> Function()? cameraCaptureHandler;

  // ==========================================
  // 3. STATE FILTER, LAYOUT, KAMERA, & HISTORY
  // ==========================================
  late List<PhotoFilterPreset> filters;
  late String selectedFilterId;
  double brightnessAdjust = 108;
  double contrastAdjust = 95;
  double saturationAdjust = 115;
  double sepiaAdjust = 5;
  String selectedSticker = '✨';

  late List<PhotoLayoutModel> _presetLayouts;
  final List<PhotoLayoutModel> _customLayouts = [];
  late String selectedLayoutId;

  static const String customLayoutsStorageKey = 'studio.customLayouts';

  CameraMode cameraMode = CameraMode.withoutBackground;
  final List<PhotoBackgroundPreset> backgrounds = BackgroundPresets.all;
  String selectedBackgroundId = BackgroundPresets.all.first.id;
  bool isProcessingBackground = false;
  bool isManualCapturing = false;
  bool isInitialized = false;

  int simulatedPoseIndex = 0;
  List<CapturedShotData> capturedSlots = [];
  bool isAutoCapturing = false;
  int? countdownNumber;
  bool flashEffect = false;

  late List<PhotoHistoryItem> historyList;
  late String selectedHistoryId;

  SharedPreferences? _preferences;
  BackgroundSegmenter? _backgroundSegmenter;
  final Map<String, Uint8List> _backgroundBytesCache = {};
  Future<void>? _initializationFuture;
  bool _disposed = false;

  StudioController() {
    _initializeModels();
    unawaited(initialize());
  }

  PhotoBackgroundPreset get activeBackground =>
      BackgroundPresets.byId(selectedBackgroundId);

  List<PhotoLayoutModel> get presetLayouts =>
      List<PhotoLayoutModel>.unmodifiable(_presetLayouts);

  List<PhotoLayoutModel> get customLayouts =>
      List<PhotoLayoutModel>.unmodifiable(_customLayouts);

  List<PhotoLayoutModel> get allLayouts => List<PhotoLayoutModel>.unmodifiable([
    ..._presetLayouts,
    ..._customLayouts,
  ]);

  List<PhotoLayoutModel> get layouts => allLayouts;

  PhotoLayoutModel get defaultLayout => _presetLayouts.first;

  bool get isBackgroundModeSupported => isBackgroundSegmentationSupported;

  bool get isBackgroundModeActive => cameraMode.usesVirtualBackground;

  bool get isCaptureBusy =>
      isAutoCapturing || isManualCapturing || isProcessingBackground;

  // ==========================================
  // INITIALIZATION & PERSISTENCE
  // ==========================================

  /// Memulihkan setelan kecil dari perangkat. Foto tidak disimpan ke
  /// SharedPreferences agar memori tidak membengkak.
  Future<void> initialize() {
    if (isInitialized) return Future<void>.value();
    return _initializationFuture ??= _initializeInternal();
  }

  Future<void> _initializeInternal() async {
    try {
      _preferences = await SharedPreferences.getInstance().timeout(
        const Duration(seconds: 3),
      );
      final restoredMode = CameraMode.fromStorage(
        _preferences?.getString('studio.cameraMode'),
      );
      if (restoredMode.usesVirtualBackground && !isBackgroundModeSupported) {
        cameraMode = CameraMode.withoutBackground;
      } else {
        cameraMode = restoredMode;
      }

      final restoredBackground = _preferences?.getString('studio.backgroundId');
      if (BackgroundPresets.contains(restoredBackground)) {
        selectedBackgroundId = restoredBackground!;
      }

      await _restoreCustomLayouts();

      final restoredLayout = _preferences?.getString('studio.layoutId');
      if (restoredLayout != null &&
          allLayouts.any((layout) => layout.id == restoredLayout)) {
        selectedLayoutId = restoredLayout;
      }

      final restoredFilter = _preferences?.getString('studio.filterId');
      if (restoredFilter != null &&
          filters.any((filter) => filter.id == restoredFilter)) {
        selectedFilterId = restoredFilter;
        final filter = activeFilter;
        brightnessAdjust = filter.defaultBrightness;
        contrastAdjust = filter.defaultContrast;
        saturationAdjust = filter.defaultSaturation;
        sepiaAdjust = filter.defaultSepia;
      }

      final restoredInterval = _preferences?.getInt('studio.shotIntervalSec');
      if (restoredInterval != null && [3, 5, 10].contains(restoredInterval)) {
        shotIntervalSec = restoredInterval;
      }

      final restoredDuration = _preferences?.getInt(
        'studio.sessionDurationMin',
      );
      if (restoredDuration != null && [5, 10, 15].contains(restoredDuration)) {
        sessionDurationMin = restoredDuration;
        sessionRemainingSec = restoredDuration * 60;
      }
      debugPrint('[Studio] Setelan lokal berhasil dipulihkan.');
    } catch (error) {
      debugPrint('[Studio] Setelan lokal dilewati: $error');
    } finally {
      isInitialized = true;
      _safeNotify();
    }
  }

  Future<void> _persistString(String key, String value) async {
    try {
      await _preferences?.setString(key, value);
    } catch (error) {
      debugPrint('[Studio] Gagal menyimpan $key: $error');
    }
  }

  Future<void> _persistInt(String key, int value) async {
    try {
      await _preferences?.setInt(key, value);
    } catch (error) {
      debugPrint('[Studio] Gagal menyimpan $key: $error');
    }
  }

  Future<void> _restoreCustomLayouts() async {
    final raw = _preferences?.getString(customLayoutsStorageKey);
    if (raw == null || raw.trim().isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        debugPrint('[Studio] Data layout custom bukan list, diabaikan.');
        return;
      }
      final restored = <PhotoLayoutModel>[];
      final usedIds = <String>{..._presetLayouts.map((item) => item.id)};
      for (final entry in decoded) {
        try {
          if (entry is! Map) continue;
          final model = PhotoLayoutModel.fromJson(
            Map<String, dynamic>.from(entry),
          );
          final slots = model.customSlots;
          if (model.id.trim().isEmpty ||
              usedIds.contains(model.id) ||
              slots == null ||
              slots.isEmpty ||
              model.slots != slots.length) {
            continue;
          }
          final geometryError = validateCustomLayout(
            name: model.name,
            slots: slots,
          );
          if (geometryError != null) {
            debugPrint(
              '[Studio] Layout custom "${model.name}" diabaikan: $geometryError',
            );
            continue;
          }
          usedIds.add(model.id);
          restored.add(model);
        } catch (error) {
          debugPrint('[Studio] Satu layout custom rusak dilewati: $error');
        }
      }
      _customLayouts
        ..clear()
        ..addAll(restored);
      debugPrint('[Studio] ${restored.length} layout custom dipulihkan.');
    } catch (error) {
      debugPrint('[Studio] Data layout custom rusak, diabaikan: $error');
    }
  }

  Future<void> _persistCustomLayouts() async {
    try {
      final raw = jsonEncode(
        _customLayouts.map((layout) => layout.toJson()).toList(),
      );
      await _preferences?.setString(customLayoutsStorageKey, raw);
    } catch (error) {
      debugPrint('[Studio] Gagal menyimpan layout custom: $error');
      persistenceNotice = 'Layout aktif di sesi ini, tetapi gagal disimpan permanen di perangkat.';
      _safeNotify();
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  bool selectCameraMode(CameraMode mode) {
    if (mode.usesVirtualBackground && !isBackgroundModeSupported) {
      persistenceNotice =
          'Mode background membutuhkan perangkat Android/iOS dengan ML Kit. '
          'Saat ini kamu tetap memakai mode tanpa background.';
      _safeNotify();
      return false;
    }
    if (cameraMode == mode) return true;
    cameraMode = mode;
    unawaited(_persistString('studio.cameraMode', mode.storageValue));
    _safeNotify();
    return true;
  }

  void selectBackground(String backgroundId) {
    if (!BackgroundPresets.contains(backgroundId)) return;
    selectedBackgroundId = backgroundId;
    unawaited(_persistString('studio.backgroundId', backgroundId));
    _safeNotify();
  }

  // ==========================================
  // PUBLIC METHODS
  // ==========================================

  void loginAsDemo() {
    authStatus = AuthStatus.authenticated;
    currentUser = UserProfile(
      name: 'Nadia Putri Pratama',
      method: 'Google Account (Gmail)',
      identifier: 'nadiaputri.studio@gmail.com',
      phoneBackup: '+62 812-8899-4421',
      avatarInitials: 'NP',
      tier: 'SnapStudio Pro Member',
      joinDate: '10 Nov 2026',
    );
    sessionUnlimited = true;
    sessionRemainingSec = 600;
    _initializeCapturedSlots(3);
    notifyListeners();
  }

  void _initializeCapturedSlots(int count) {
    capturedSlots = List.generate(
      count,
      (index) => CapturedShotData(
        poseIndex: index,
        label: 'POSE ${index + 1}',
        capturedAt: DateTime.now().subtract(Duration(minutes: index + 1)),
      ),
    );
    notifyListeners();
  }

  void updatePhotoEffects({
    bool? grain,
    bool? vignette,
    bool? lightLeak,
    bool? timestamp,
  }) {
    if (grain != null) grainEnabled = grain;
    if (vignette != null) vignetteEnabled = vignette;
    if (lightLeak != null) lightLeakEnabled = lightLeak;
    if (timestamp != null) timestampEnabled = timestamp;
    notifyListeners();
  }

  void deleteHistoryItem(String historyId) {
    historyList.removeWhere((item) => item.id == historyId);
    notifyListeners();
  }

  void clearHistory() {
    historyList.clear();
    sessionRemainingSec = 600;
    notifyListeners();
  }

  void loadHistorySessionForRetake(String historyId) {
    final item = historyList.firstWhere(
      (entry) => entry.id == historyId,
      orElse: () => historyList.first,
    );
    sessionRemainingSec = item.initialDurationSec;
    if (allLayouts.any((layout) => layout.id == item.layoutId)) {
      selectedLayoutId = item.layoutId;
    }
    if (filters.any((filter) => filter.id == item.filterId)) {
      selectedFilterId = item.filterId;
    }
    cameraMode = item.cameraMode;
    if (item.backgroundId != null &&
        BackgroundPresets.contains(item.backgroundId)) {
      selectedBackgroundId = item.backgroundId!;
    }
    capturedSlots = List<CapturedShotData>.from(item.photos);
    activeTabIndex = 0;
    notifyListeners();
  }

  Future<String?> deleteCustomLayout(String layoutId) async {
    final index = _customLayouts.indexWhere((layout) => layout.id == layoutId);
    if (index < 0) {
      return 'Layout bawaan tidak dapat dihapus.';
    }
    final wasActive = selectedLayoutId == layoutId;
    _customLayouts.removeAt(index);
    if (wasActive) {
      selectedLayoutId = defaultLayout.id;
      capturedSlots = [];
      await _persistString('studio.layoutId', selectedLayoutId);
    }
    _safeNotify();
    await _persistCustomLayouts();
    return null;
  }

  void extendSession() {
    if (!sessionUnlimited) {
      sessionRemainingSec = sessionRemainingSec + 300; // +5 menit
    }
    notifyListeners();
  }

  /// Notifikasi persistensi yang belum sempat ditampilkan ke user.
  String? persistenceNotice;

  /// Mengambil lalu membersihkan notifikasi persistensi.
  /// Sengaja TIDAK memanggil [notifyListeners] agar listener di view
  /// tidak memicu rantai notifikasi tak berujung.
  String? consumePersistenceNotice() {
    final notice = persistenceNotice;
    persistenceNotice = null;
    return notice;
  }

  void cancelCapture() {
    isAutoCapturing = false;
    isManualCapturing = false;
    countdownNumber = null;
    notifyListeners();
  }

  /// Menjalankan sesi satu jepretan untuk mengganti slot tertentu.
  void retakeSpecificSlot(int slotIndex) {
    if (isCaptureBusy) return;
    if (slotIndex < 0 || slotIndex >= activeLayout.slots) return;
    unawaited(_retakeSlot(slotIndex));
  }

  void _initializeModels() {
    filters = const [
      PhotoFilterPreset(
        id: 'normal',
        name: 'Studio Natural',
        badge: 'Original',
        description:
            'Pencahayaan asli studio dengan warna jernih dan seimbang.',
        overlayTint: Colors.transparent,
        defaultBrightness: 100,
        defaultContrast: 100,
        defaultSaturation: 100,
        defaultSepia: 0,
      ),
      PhotoFilterPreset(
        id: 'soft-peach',
        name: 'Soft Peach K-Booth',
        badge: 'Populer',
        description: 'Nuansa pastel merah muda hangat ala photobooth Korea.',
        overlayTint: Color(0x24FFB6C1),
        defaultBrightness: 108,
        defaultContrast: 95,
        defaultSaturation: 115,
        defaultSepia: 5,
      ),
      PhotoFilterPreset(
        id: 'bw-noir',
        name: 'Classic B&W Noir',
        badge: 'Klasik',
        description:
            'Hitam putih kontras tinggi dengan kesan dramatis dan elegan.',
        overlayTint: Color(0x18000000),
        defaultBrightness: 102,
        defaultContrast: 125,
        defaultSaturation: 0,
        defaultSepia: 0,
      ),
      PhotoFilterPreset(
        id: 'cyber-neon',
        name: 'Cyber Neon Glow',
        badge: 'Futuristik',
        description: 'Sentuhan magenta dan biru elektrik malam hari.',
        overlayTint: Color(0x2E8B5CF6),
        defaultBrightness: 105,
        defaultContrast: 120,
        defaultSaturation: 145,
        defaultSepia: 0,
      ),
      PhotoFilterPreset(
        id: 'vintage-90s',
        name: 'Vintage 90s Film',
        badge: 'Retro',
        description:
            'Tone kamera analog era 90-an dengan warna hangat nostalgik.',
        overlayTint: Color(0x22F59E0B),
        defaultBrightness: 98,
        defaultContrast: 108,
        defaultSaturation: 85,
        defaultSepia: 45,
      ),
      PhotoFilterPreset(
        id: 'cool-winter',
        name: 'Cool Nordic Blue',
        badge: 'Estetik',
        description: 'Tone dingin kebiruan yang bersih dan modern.',
        overlayTint: Color(0x2438BDF8),
        defaultBrightness: 105,
        defaultContrast: 105,
        defaultSaturation: 90,
        defaultSepia: 0,
      ),
    ];
    selectedFilterId = filters[1].id;

    _presetLayouts = FramePresets.defaults();
    selectedLayoutId = _presetLayouts.first.id;

    historyList = [
      PhotoHistoryItem(
        id: 'hist-101',
        title: 'Sesi Weekend Glow',
        timestamp: 'Hari ini, 14:20 WIB',
        layoutId: 'strip-4',
        filterId: 'soft-peach',
        customFrameColor: const Color(0xFF18181B),
        sticker: '✨',
        initialDurationSec: 600,
        cameraMode: CameraMode.withoutBackground,
        photos: [
          CapturedShotData(
            poseIndex: 0,
            label: 'POSE #1 • PEACE',
            capturedAt: DateTime.now(),
          ),
          CapturedShotData(
            poseIndex: 1,
            label: 'POSE #2 • SMILE',
            capturedAt: DateTime.now(),
          ),
          CapturedShotData(
            poseIndex: 2,
            label: 'POSE #3 • COOL',
            capturedAt: DateTime.now(),
          ),
          CapturedShotData(
            poseIndex: 3,
            label: 'POSE #4 • WINK',
            capturedAt: DateTime.now(),
          ),
        ],
      ),
      PhotoHistoryItem(
        id: 'hist-102',
        title: 'Neon Night Duo',
        timestamp: 'Kemarin, 19:45 WIB',
        layoutId: 'grid-2x2',
        filterId: 'cyber-neon',
        customFrameColor: const Color(0xFFFDF2F8),
        sticker: '💖',
        initialDurationSec: 600,
        cameraMode: CameraMode.withBackground,
        backgroundId: 'lilac-dream',
        photos: [
          CapturedShotData(
            poseIndex: 3,
            label: 'SHOT #1 • NEON',
            capturedAt: DateTime.now(),
          ),
          CapturedShotData(
            poseIndex: 4,
            label: 'SHOT #2 • VIBE',
            capturedAt: DateTime.now(),
          ),
          CapturedShotData(
            poseIndex: 5,
            label: 'SHOT #3 • PARTY',
            capturedAt: DateTime.now(),
          ),
          CapturedShotData(
            poseIndex: 1,
            label: 'SHOT #4 • CHEERS',
            capturedAt: DateTime.now(),
          ),
        ],
      ),
    ];
    selectedHistoryId = historyList.first.id;
  }

  /// Generator koordinat slot otomatis berdasarkan jumlah slot & kolom
  static List<CustomSlotBox> generateDefaultFreeformSlots(int count, int cols) {
    final int rows = (count / cols).ceil();
    const double padX = 7.0;
    const double padY = 6.0;
    const double bottomReserved = 13.0;
    final double availW = 100.0 - padX * (cols + 1);
    final double availH = 100.0 - bottomReserved - padY * (rows + 1);
    final double slotW = (availW / cols).clamp(16.0, 90.0);
    final double slotH = (availH / rows).clamp(12.0, 85.0);

    return List.generate(count, (idx) {
      final int c = idx % cols;
      final int r = idx ~/ cols;
      return CustomSlotBox(
        id: 'slot-${idx + 1}-${DateTime.now().microsecondsSinceEpoch}',
        x: (padX + c * (slotW + padX)).roundToDouble(),
        y: (padY + r * (slotH + padY)).roundToDouble(),
        w: slotW.roundToDouble(),
        h: slotH.roundToDouble(),
        radius: 8.0,
        rotation: 0.0,
      );
    });
  }

  // Getters untuk Model Aktif
  PhotoLayoutModel get activeLayout => allLayouts.firstWhere(
    (l) => l.id == selectedLayoutId,
    orElse: () => defaultLayout,
  );

  PhotoFilterPreset get activeFilter => filters.firstWhere(
    (f) => f.id == selectedFilterId,
    orElse: () => filters.first,
  );

  PhotoHistoryItem get activeHistoryItem => historyList.firstWhere(
    (h) => h.id == selectedHistoryId,
    orElse: () => historyList.first,
  );

  List<double> get currentActiveColorMatrix => activeFilter.buildColorMatrix(
    brightness: brightnessAdjust,
    contrast: contrastAdjust,
    saturation: saturationAdjust,
    sepia: sepiaAdjust,
  );

  // ==========================================
  // ACTION CONTROLLER: LOGIN, REGISTER, LOGOUT
  // ==========================================
  void loginWithUser(UserProfile user) {
    currentUser = user;
    authStatus = AuthStatus.transitioningIn;
    notifyListeners();

    Future.delayed(const Duration(milliseconds: 1600), () {
      authStatus = AuthStatus.authenticated;
      _startSessionCountdown();
      notifyListeners();
    });
  }

  void logout() {
    _sessionTimer?.cancel();
    authStatus = AuthStatus.transitioningOut;
    notifyListeners();

    Future.delayed(const Duration(milliseconds: 1300), () {
      authStatus = AuthStatus.unauthenticated;
      activeTabIndex = 0;
      notifyListeners();
    });
  }

  void _startSessionCountdown() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (sessionRemainingSec > 0) {
        sessionRemainingSec--;
        notifyListeners();
      } else {
        timer.cancel();
      }
    });
  }

  // ==========================================
  // ACTION CONTROLLER: NAVIGASI & PENGATURAN
  // ==========================================
  void setTabIndex(int index) {
    activeTabIndex = index;
    notifyListeners();
  }

  void setShotInterval(int seconds) {
    shotIntervalSec = seconds;
    unawaited(_persistInt('studio.shotIntervalSec', seconds));
    notifyListeners();
  }

  void setSessionDuration(int minutes) {
    sessionDurationMin = minutes;
    sessionRemainingSec = minutes * 60;
    unawaited(_persistInt('studio.sessionDurationMin', minutes));
    notifyListeners();
  }

  void selectLayout(String layoutId) {
    if (!allLayouts.any((layout) => layout.id == layoutId)) return;
    selectedLayoutId = layoutId;
    capturedSlots = [];
    unawaited(_persistString('studio.layoutId', layoutId));
    notifyListeners();
  }

  void selectFilter(String filterId) {
    selectedFilterId = filterId;
    final f = activeFilter;
    brightnessAdjust = f.defaultBrightness;
    contrastAdjust = f.defaultContrast;
    saturationAdjust = f.defaultSaturation;
    sepiaAdjust = f.defaultSepia;
    unawaited(_persistString('studio.filterId', filterId));
    notifyListeners();
  }

  void updateFineTuneFilter({
    double? brightness,
    double? contrast,
    double? saturation,
    double? sepia,
  }) {
    if (brightness != null) brightnessAdjust = brightness;
    if (contrast != null) contrastAdjust = contrast;
    if (saturation != null) saturationAdjust = saturation;
    if (sepia != null) sepiaAdjust = sepia;
    notifyListeners();
  }

  void resetFineTuneFilter() {
    final f = activeFilter;
    brightnessAdjust = f.defaultBrightness;
    contrastAdjust = f.defaultContrast;
    saturationAdjust = f.defaultSaturation;
    sepiaAdjust = f.defaultSepia;
    notifyListeners();
  }

  void selectSticker(String stk) {
    selectedSticker = stk;
    notifyListeners();
  }

  // ==========================================
  // ACTION CONTROLLER: PEMOTRETAN STUDIO
  // ==========================================
  void cycleSimulatedPose() {
    simulatedPoseIndex = (simulatedPoseIndex + 1) % 6;
    notifyListeners();
  }

  void clearCapturedSlots() {
    if (isCaptureBusy) return;
    capturedSlots = [];
    notifyListeners();
  }

  Future<Uint8List?> _captureCameraPhoto() async {
    final handler = cameraCaptureHandler;
    if (handler == null) return null;
    try {
      final bytes = await handler().timeout(const Duration(seconds: 10));
      if (bytes != null && bytes.isNotEmpty) return bytes;
      debugPrint('[Studio] Handler kamera mengembalikan data kosong.');
    } catch (error, stack) {
      debugPrint('[Studio] Jepretan kamera gagal: $error\n$stack');
    }
    return null;
  }

  Future<Uint8List?> _applySelectedBackground(Uint8List originalBytes) async {
    if (!cameraMode.usesVirtualBackground) return originalBytes;
    if (!isBackgroundModeSupported) return originalBytes;

    isProcessingBackground = true;
    _safeNotify();
    try {
      final normalized = await BackgroundCompositor.normalizeForSegmentation(
        originalBytes,
      );
      final segmenter = _backgroundSegmenter ??= createBackgroundSegmenter();
      final mask = await segmenter.segment(normalized);
      if (mask == null || !mask.isValid) {
        throw Exception('Objek utama belum terdeteksi oleh ML Kit.');
      }
      final backgroundBytes = await _loadBackgroundBytes(
        activeBackground.assetPath,
      );
      final composed = await BackgroundCompositor.compose(
        subjectBytes: normalized,
        backgroundBytes: backgroundBytes,
        mask: mask,
      );
      if (composed == null || composed.isEmpty) {
        throw Exception('Komposit background gagal dibuat.');
      }
      debugPrint('[Studio] Background berhasil diterapkan.');
      return composed;
    } catch (error) {
      debugPrint('[Studio] Background dilewati: $error');
      persistenceNotice =
          'Background otomatis gagal diterapkan. Foto asli tetap disimpan.';
      return originalBytes;
    } finally {
      isProcessingBackground = false;
      _safeNotify();
    }
  }

  Future<Uint8List> _loadBackgroundBytes(String assetPath) async {
    final cached = _backgroundBytesCache[assetPath];
    if (cached != null) return cached;
    final data = await rootBundle.load(assetPath);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    _backgroundBytesCache[assetPath] = bytes;
    return bytes;
  }

  Future<void> takeSingleManualShot() async {
    if (isCaptureBusy) return;
    isManualCapturing = true;
    if (capturedSlots.length >= activeLayout.slots) {
      capturedSlots = [];
    }
    _triggerShutterFlash();
    _safeNotify();

    try {
      final rawBytes = await _captureCameraPhoto();
      final imageBytes = rawBytes == null
          ? null
          : await _applySelectedBackground(rawBytes);
      if (!isManualCapturing) return;

      final nextShotNum = capturedSlots.length + 1;
      final pose = (simulatedPoseIndex + nextShotNum) % 6;
      simulatedPoseIndex = (simulatedPoseIndex + 1) % 6;
      capturedSlots = [
        ...capturedSlots,
        CapturedShotData(
          poseIndex: pose,
          label: imageBytes != null
              ? 'SHOT #$nextShotNum • STUDIO'
              : 'SHOT #$nextShotNum • SIMULASI',
          capturedAt: DateTime.now(),
          imageBytes: imageBytes,
        ),
      ];
    } finally {
      isManualCapturing = false;
      _safeNotify();
    }
  }

  Future<void> startAutoPhotoSession(VoidCallback onComplete) async {
    if (isAutoCapturing) return;
    isAutoCapturing = true;
    capturedSlots = [];
    _safeNotify();
    var completed = false;

    try {
      final totalNeeded = activeLayout.slots;
      for (int shot = 1; shot <= totalNeeded; shot++) {
        if (!isAutoCapturing) break;
        for (int c = shotIntervalSec; c > 0; c--) {
          if (!isAutoCapturing) break;
          countdownNumber = c;
          _safeNotify();
          await Future.delayed(const Duration(milliseconds: 900));
        }
        if (!isAutoCapturing) break;

        countdownNumber = null;
        _triggerShutterFlash();
        final rawBytes = await _captureCameraPhoto();
        if (!isAutoCapturing) break;
        final imageBytes = rawBytes == null
            ? null
            : await _applySelectedBackground(rawBytes);
        if (!isAutoCapturing) break;

        final pose = (simulatedPoseIndex + shot) % 6;
        simulatedPoseIndex = (simulatedPoseIndex + 1) % 6;
        capturedSlots = [
          ...capturedSlots,
          CapturedShotData(
            poseIndex: pose,
            label: imageBytes != null
                ? 'AUTO #$shot • STUDIO'
                : 'AUTO #$shot • SIMULASI',
            capturedAt: DateTime.now(),
            imageBytes: imageBytes,
          ),
        ];
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 500));
      }
      completed = isAutoCapturing;
    } finally {
      isAutoCapturing = false;
      countdownNumber = null;
      isProcessingBackground = false;
      _safeNotify();
    }
    if (completed) onComplete();
  }

  Future<void> _retakeSlot(int slotIndex) async {
    isManualCapturing = true;
    retakingSlotIndex = slotIndex;
    _safeNotify();
    try {
      for (int c = shotIntervalSec; c > 0; c--) {
        if (!isManualCapturing) return;
        countdownNumber = c;
        _safeNotify();
        await Future.delayed(const Duration(milliseconds: 900));
      }
      countdownNumber = null;
      _triggerShutterFlash();
      final rawBytes = await _captureCameraPhoto();
      if (!isManualCapturing) return;
      final imageBytes = rawBytes == null
          ? null
          : await _applySelectedBackground(rawBytes);
      if (!isManualCapturing) return;

      final shot = CapturedShotData(
        poseIndex: (simulatedPoseIndex + slotIndex + 1) % 6,
        label: imageBytes != null
            ? 'RETAKE #${slotIndex + 1} • STUDIO'
            : 'RETAKE #${slotIndex + 1} • SIMULASI',
        capturedAt: DateTime.now(),
        imageBytes: imageBytes,
      );
      simulatedPoseIndex = (simulatedPoseIndex + 1) % 6;
      if (slotIndex < capturedSlots.length) {
        final next = List<CapturedShotData>.from(capturedSlots);
        next[slotIndex] = shot;
        capturedSlots = next;
      } else if (capturedSlots.length < activeLayout.slots) {
        capturedSlots = [...capturedSlots, shot];
      }
    } finally {
      isManualCapturing = false;
      isProcessingBackground = false;
      retakingSlotIndex = null;
      countdownNumber = null;
      _safeNotify();
    }
  }

  void _triggerShutterFlash() {
    flashEffect = true;
    _safeNotify();
    Future.delayed(const Duration(milliseconds: 220), () {
      flashEffect = false;
      _safeNotify();
    });
  }

  bool saveCurrentSessionToHistory() {
    if (capturedSlots.isEmpty) return false;
    final total = activeLayout.slots;
    final filledShots = List.generate(
      total,
      (index) => capturedSlots[index % capturedSlots.length],
    );

    final newItem = PhotoHistoryItem(
      id: 'hist-${DateTime.now().millisecondsSinceEpoch}',
      title: 'Sesi ${activeLayout.name}',
      timestamp: 'Baru saja • Hari ini',
      layoutId: activeLayout.id,
      filterId: activeFilter.id,
      customFrameColor: activeLayout.frameColor,
      sticker: selectedSticker,
      initialDurationSec: sessionDurationMin * 60,
      photos: filledShots,
      cameraMode: cameraMode,
      backgroundId: cameraMode.usesVirtualBackground
          ? selectedBackgroundId
          : null,
    );

    historyList = [newItem, ...historyList];
    selectedHistoryId = newItem.id;
    activeTabIndex = 3; // Pindah ke View History
    notifyListeners();
    return true;
  }

  // ==========================================
  // ACTION CONTROLLER: CUSTOM LAYOUT & DESIGN
  // ==========================================

  String? validateCustomLayout({
    required String name,
    required List<CustomSlotBox> slots,
  }) {
    if (name.trim().isEmpty) {
      return 'Nama layout wajib diisi.';
    }
    if (slots.isEmpty) {
      return 'Minimal harus ada 1 slot foto.';
    }
    if (slots.length > 6) {
      return 'Maksimal 6 slot foto dalam 1 layout.';
    }
    const tolerance = 0.05;
    final occupied = <Rect>[];
    for (var index = 0; index < slots.length; index++) {
      final slot = slots[index];
      if (slot.w <= 0 || slot.h <= 0) {
        return 'Ukuran slot ${index + 1} tidak valid.';
      }
      if (slot.x < -tolerance ||
          slot.y < -tolerance ||
          slot.x + slot.w > 100 + tolerance ||
          slot.y + slot.h > 100 + tolerance) {
        return 'Slot ${index + 1} keluar dari kanvas.';
      }
      final rect = Rect.fromLTWH(slot.x, slot.y, slot.w, slot.h);
      for (var other = 0; other < occupied.length; other++) {
        final overlap = occupied[other].intersect(rect);
        if (overlap.width > 0.5 && overlap.height > 0.5) {
          return 'Slot ${other + 1} dan slot ${index + 1} saling menimpa.';
        }
      }
      occupied.add(rect);
    }
    return null;
  }

  String _generateCustomLayoutId() {
    var candidate = 'custom-${DateTime.now().microsecondsSinceEpoch}';
    var attempt = 0;
    while (allLayouts.any((layout) => layout.id == candidate)) {
      attempt++;
      candidate = 'custom-${DateTime.now().microsecondsSinceEpoch}-$attempt';
    }
    return candidate;
  }

  Future<String?> saveOrUpdateCustomLayout({
    String? existingId,
    required String name,
    required Color frameColor,
    required Color textColor,
    required String watermark,
    String? customDesignPresetTheme,
    Uint8List? customDesignBytes,
    required DesignLayerMode designLayerMode,
    required String canvasRatio,
    double? customAspectRatio,
    required List<CustomSlotBox> customSlots,
  }) async {
    final validationError = validateCustomLayout(
      name: name,
      slots: customSlots,
    );
    if (validationError != null) return validationError;

    if (existingId != null &&
        !_customLayouts.any((item) => item.id == existingId)) {
      return 'Layout bawaan tidak dapat diedit dari sini.';
    }

    final bool hasImportedDesign =
        customDesignPresetTheme != null || customDesignBytes != null;
    final layoutObj = PhotoLayoutModel(
      id: existingId ?? _generateCustomLayoutId(),
      name: name.trim(),
      slots: customSlots.length,
      cols: 1,
      frameColor: frameColor,
      textColor: textColor,
      accentTag: hasImportedDesign ? 'Imported Design' : 'Custom Layout',
      watermark: watermark.trim(),
      customDesignPresetTheme: customDesignPresetTheme,
      customDesignBytes: customDesignBytes,
      customAspectRatio: customAspectRatio,
      designLayerMode: designLayerMode,
      canvasRatio: canvasRatio,
      customSlots: List<CustomSlotBox>.from(customSlots),
      isCustom: true,
    );

    if (existingId != null) {
      final index = _customLayouts.indexWhere((item) => item.id == existingId);
      _customLayouts[index] = layoutObj;
    } else {
      _customLayouts.insert(0, layoutObj);
    }

    selectedLayoutId = layoutObj.id;
    capturedSlots = [];
    _safeNotify();
    await _persistCustomLayouts();
    await _persistString('studio.layoutId', layoutObj.id);
    debugPrint(
      '[Studio] Layout custom "${layoutObj.name}" disimpan (${layoutObj.slots} slot).',
    );
    return null;
  }

  // ==========================================
  // ACTION CONTROLLER: HISTORY & AKUN
  // ==========================================
  void selectHistoryItem(String id) {
    selectedHistoryId = id;
    notifyListeners();
  }

  void updateHistoryItem(
    String id, {
    String? layoutId,
    String? filterId,
    Color? customFrameColor,
    String? sticker,
  }) {
    historyList = historyList.map((item) {
      if (item.id != id) return item;
      return item.copyWith(
        layoutId: layoutId,
        filterId: filterId,
        customFrameColor: customFrameColor,
        sticker: sticker,
      );
    }).toList();
    notifyListeners();
  }

  void updateProfileInfo({required String name, required String phone}) {
    currentUser = currentUser.copyWith(
      name: name.trim().isEmpty ? currentUser.name : name.trim(),
      phoneBackup: phone.trim().isEmpty
          ? currentUser.phoneBackup
          : phone.trim(),
    );
    notifyListeners();
  }

  void switchActiveAccount(UserProfile account) {
    currentUser = account;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionTimer?.cancel();
    final segmenter = _backgroundSegmenter;
    _backgroundSegmenter = null;
    if (segmenter != null) {
      unawaited(segmenter.close());
    }
    super.dispose();
  }
}
