import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/filter_model.dart';
import '../models/layout_model.dart';
import '../models/history_model.dart';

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
  Timer? _sessionTimer;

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

  late List<PhotoLayoutModel> layouts;
  late String selectedLayoutId;

  int simulatedPoseIndex = 0;
  List<CapturedShotData> capturedSlots = [];
  bool isAutoCapturing = false;
  int? countdownNumber;
  bool flashEffect = false;

  late List<PhotoHistoryItem> historyList;
  late String selectedHistoryId;

  StudioController() {
    _initializeModels();
  }

  void _initializeModels() {
    filters = const [
      PhotoFilterPreset(
        id: 'normal',
        name: 'Studio Natural',
        badge: 'Original',
        description: 'Pencahayaan asli studio dengan warna jernih dan seimbang.',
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
        description: 'Hitam putih kontras tinggi dengan kesan dramatis dan elegan.',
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
        description: 'Tone kamera analog era 90-an dengan warna hangat nostalgik.',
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

    layouts = [
      PhotoLayoutModel(
        id: 'strip-4',
        name: 'Classic 4-Strip Vertical',
        slots: 4,
        cols: 1,
        frameColor: const Color(0xFF18181B),
        textColor: Colors.white,
        accentTag: 'Best Seller',
        watermark: 'SNAPSTUDIO • LIFE4CUTS',
        canvasRatio: '1:2',
        customSlots: generateDefaultFreeformSlots(4, 1),
      ),
      PhotoLayoutModel(
        id: 'grid-2x2',
        name: 'Modern 2x2 Grid Box',
        slots: 4,
        cols: 2,
        frameColor: const Color(0xFFFDF2F8),
        textColor: const Color(0xFF831843),
        accentTag: 'Couple Favorite',
        watermark: 'SWEET MOMENTS • SNAPSTUDIO',
        canvasRatio: '2:3',
        customSlots: generateDefaultFreeformSlots(4, 2),
      ),
      PhotoLayoutModel(
        id: 'polaroid-1',
        name: 'Single Polaroid Frame',
        slots: 1,
        cols: 1,
        frameColor: Colors.white,
        textColor: const Color(0xFF1E293B),
        accentTag: 'Minimalis',
        watermark: 'CAPTURED TODAY',
        canvasRatio: '1:1',
        customSlots: const [
          CustomSlotBox(id: 'p1', x: 8, y: 8, w: 84, h: 72, radius: 10),
        ],
      ),
      PhotoLayoutModel(
        id: 'strip-3',
        name: 'Pastel 3-Cut Story',
        slots: 3,
        cols: 1,
        frameColor: const Color(0xFFEDE9FE),
        textColor: const Color(0xFF4C1D95),
        accentTag: 'Aesthetic',
        watermark: 'DREAMY STUDIO BOOTH',
        canvasRatio: '1:2',
        customSlots: generateDefaultFreeformSlots(3, 1),
      ),
    ];
    selectedLayoutId = layouts[0].id;

    historyList = [
      PhotoHistoryItem(
        id: 'hist-101',
        title: 'Sesi Weekend Glow',
        timestamp: 'Hari ini, 14:20 WIB',
        layoutId: 'strip-4',
        filterId: 'soft-peach',
        customFrameColor: const Color(0xFF18181B),
        sticker: '✨',
        photos: [
          CapturedShotData(poseIndex: 0, label: 'POSE #1 • PEACE', capturedAt: DateTime.now()),
          CapturedShotData(poseIndex: 1, label: 'POSE #2 • SMILE', capturedAt: DateTime.now()),
          CapturedShotData(poseIndex: 2, label: 'POSE #3 • COOL', capturedAt: DateTime.now()),
          CapturedShotData(poseIndex: 3, label: 'POSE #4 • WINK', capturedAt: DateTime.now()),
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
        photos: [
          CapturedShotData(poseIndex: 3, label: 'SHOT #1 • NEON', capturedAt: DateTime.now()),
          CapturedShotData(poseIndex: 4, label: 'SHOT #2 • VIBE', capturedAt: DateTime.now()),
          CapturedShotData(poseIndex: 5, label: 'SHOT #3 • PARTY', capturedAt: DateTime.now()),
          CapturedShotData(poseIndex: 1, label: 'SHOT #4 • CHEERS', capturedAt: DateTime.now()),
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
  PhotoLayoutModel get activeLayout =>
      layouts.firstWhere((l) => l.id == selectedLayoutId, orElse: () => layouts.first);

  PhotoFilterPreset get activeFilter =>
      filters.firstWhere((f) => f.id == selectedFilterId, orElse: () => filters.first);

  PhotoHistoryItem get activeHistoryItem =>
      historyList.firstWhere((h) => h.id == selectedHistoryId, orElse: () => historyList.first);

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
    notifyListeners();
  }

  void setSessionDuration(int minutes) {
    sessionDurationMin = minutes;
    sessionRemainingSec = minutes * 60;
    notifyListeners();
  }

  void selectLayout(String layoutId) {
    selectedLayoutId = layoutId;
    capturedSlots = [];
    notifyListeners();
  }

  void selectFilter(String filterId) {
    selectedFilterId = filterId;
    final f = activeFilter;
    brightnessAdjust = f.defaultBrightness;
    contrastAdjust = f.defaultContrast;
    saturationAdjust = f.defaultSaturation;
    sepiaAdjust = f.defaultSepia;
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
    if (isAutoCapturing) return;
    capturedSlots = [];
    notifyListeners();
  }

  void takeSingleManualShot() {
    if (isAutoCapturing) return;
    if (capturedSlots.length >= activeLayout.slots) {
      capturedSlots = [];
    }
    _triggerShutterFlash();
    final nextShotNum = capturedSlots.length + 1;
    final pose = (simulatedPoseIndex + nextShotNum) % 6;
    simulatedPoseIndex = (simulatedPoseIndex + 1) % 6;

    capturedSlots = [
      ...capturedSlots,
      CapturedShotData(
        poseIndex: pose,
        label: 'SHOT #$nextShotNum • STUDIO',
        capturedAt: DateTime.now(),
      ),
    ];
    notifyListeners();
  }

  Future<void> startAutoPhotoSession(VoidCallback onComplete) async {
    if (isAutoCapturing) return;
    isAutoCapturing = true;
    capturedSlots = [];
    notifyListeners();

    final totalNeeded = activeLayout.slots;
    for (int shot = 1; shot <= totalNeeded; shot++) {
      for (int c = shotIntervalSec; c > 0; c--) {
        countdownNumber = c;
        notifyListeners();
        await Future.delayed(const Duration(milliseconds: 900));
      }
      countdownNumber = null;
      _triggerShutterFlash();

      final pose = (simulatedPoseIndex + shot) % 6;
      simulatedPoseIndex = (simulatedPoseIndex + 1) % 6;
      capturedSlots = [
        ...capturedSlots,
        CapturedShotData(
          poseIndex: pose,
          label: 'AUTO #$shot • POSE',
          capturedAt: DateTime.now(),
        ),
      ];
      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 500));
    }

    isAutoCapturing = false;
    notifyListeners();
    onComplete();
  }

  void _triggerShutterFlash() {
    flashEffect = true;
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 220), () {
      flashEffect = false;
      notifyListeners();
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
      photos: filledShots,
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
  void saveOrUpdateCustomLayout({
    String? existingId,
    required String name,
    required Color frameColor,
    required Color textColor,
    required String watermark,
    String? customDesignPresetTheme,
    String? customDesignImageUrl,
    Uint8List? customDesignBytes,
    required DesignLayerMode designLayerMode,
    required String canvasRatio,
    required List<CustomSlotBox> customSlots,
  }) {
    final bool hasImportedDesign = customDesignPresetTheme != null ||
        (customDesignImageUrl != null && customDesignImageUrl.isNotEmpty) ||
        customDesignBytes != null;

    final layoutObj = PhotoLayoutModel(
      id: existingId ?? 'custom-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim().isEmpty
          ? 'Custom Design #${layouts.length + 1}'
          : name.trim(),
      slots: customSlots.length,
      cols: 1,
      frameColor: frameColor,
      textColor: textColor,
      accentTag: hasImportedDesign ? 'Imported Design' : 'Custom Layout',
      watermark: watermark.trim(),
      customDesignPresetTheme: customDesignPresetTheme,
      customDesignImageUrl: customDesignImageUrl,
      customDesignBytes: customDesignBytes,
      designLayerMode: designLayerMode,
      canvasRatio: canvasRatio,
      customSlots: List<CustomSlotBox>.from(customSlots),
    );

    if (existingId != null) {
      layouts = layouts
          .map((item) => item.id == existingId ? layoutObj : item)
          .toList();
    } else {
      layouts = [layoutObj, ...layouts];
    }

    selectedLayoutId = layoutObj.id;
    capturedSlots = [];
    notifyListeners();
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
      phoneBackup: phone.trim().isEmpty ? currentUser.phoneBackup : phone.trim(),
    );
    notifyListeners();
  }

  void switchActiveAccount(UserProfile account) {
    currentUser = account;
    notifyListeners();
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }
}