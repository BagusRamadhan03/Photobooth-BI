import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'account_settings_view.dart';
import 'components/ui_kit.dart';
import 'history_editor_view.dart';
import 'layout_manager_view.dart';
import 'photo_booth_view.dart';

class MainShellView extends StatelessWidget {
  const MainShellView({super.key});

  String _formatRemainingTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  static const _tabs = <_ShellTab>[
    _ShellTab(
      label: 'Studio',
      icon: Icons.camera_alt_outlined,
      selectedIcon: Icons.camera_alt_rounded,
      title: 'Studio Kamera',
      subtitle: 'Abadikan momen terbaikmu hari ini',
    ),
    _ShellTab(
      label: 'Layout',
      icon: Icons.dashboard_customize_outlined,
      selectedIcon: Icons.dashboard_customize_rounded,
      title: 'Layout Foto',
      subtitle: 'Pilih frame favorit atau buat desain sendiri',
    ),
    _ShellTab(
      label: 'Galeri',
      icon: Icons.photo_library_outlined,
      selectedIcon: Icons.photo_library_rounded,
      title: 'Galeri Foto',
      subtitle: 'Semua kenangan tersimpan rapi di sini',
    ),
    _ShellTab(
      label: 'Akun',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      title: 'Akun Saya',
      subtitle: 'Kelola profil dan sesi studio',
    ),
  ];

  Widget _buildTimer(StudioController controller, {bool compact = false}) {
    final unlimited = controller.sessionUnlimited;
    final expired = controller.sessionExpired;
    final urgent =
        !unlimited && !expired && controller.sessionRemainingSec <= 60;
    final showExtendHint = !unlimited && !compact;

    final label = unlimited
        ? 'Tanpa Batas'
        : expired
        ? 'Waktu habis'
        : _formatRemainingTime(controller.sessionRemainingSec);

    final foreground = expired
        ? AppColors.danger
        : unlimited
        ? AppColors.lavenderDeep
        : urgent
        ? AppColors.danger
        : AppColors.dark;

    return Tooltip(
      message: unlimited
          ? 'Sesi studio tanpa batas waktu'
          : expired
          ? 'Ketuk untuk tambah 5 menit'
          : 'Ketuk untuk tambah 5 menit',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: unlimited ? null : () => controller.extendSession(),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              gradient: expired || urgent
                  ? LinearGradient(
                      colors: [
                        AppColors.danger.withValues(alpha: 0.14),
                        AppColors.peach.withValues(alpha: 0.22),
                      ],
                    )
                  : unlimited
                  ? AppColors.pastelGradient
                  : AppColors.mintGradient,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: expired || urgent
                    ? AppColors.danger.withValues(alpha: 0.3)
                    : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  unlimited
                      ? Icons.all_inclusive_rounded
                      : expired
                      ? Icons.timer_off_outlined
                      : Icons.timer_outlined,
                  size: compact ? 14 : 16,
                  color: foreground,
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w800,
                    fontSize: compact ? 11 : 12,
                    color: foreground,
                  ),
                ),
                if (showExtendHint) ...[
                  const SizedBox(width: 6),
                  Text(
                    expired ? '+5 mnt' : '+5',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: foreground.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(StudioController controller) {
    return GestureDetector(
      onTap: () => controller.setTabIndex(3),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          controller.currentUser.avatarInitials,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildMobileAppBar(StudioController controller) {
    return AppBar(
      toolbarHeight: 68,
      titleSpacing: 18,
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.camera_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Baroedak',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ],
      ),
      actions: [
        _buildTimer(controller, compact: true),
        const SizedBox(width: 10),
        _buildAvatar(controller),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _buildDesktopHeader(StudioController controller) {
    final tab = _tabs[controller.activeTabIndex.clamp(0, _tabs.length - 1)];
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HALO, ${controller.currentUser.name.split(' ').first.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: AppColors.primaryDeep,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tab.title,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  tab.subtitle,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          _buildTimer(controller),
          const SizedBox(width: 12),
          _buildAvatar(controller),
        ],
      ),
    );
  }

  Widget _buildSideNavigation(StudioController controller) {
    return Container(
      width: 244,
      padding: const EdgeInsets.fromLTRB(18, 20, 0, 20),
      child: SoftCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 20),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.camera_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Baroedak',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          'Photobooth Studio',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            for (int i = 0; i < _tabs.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _SideNavTile(
                  tab: _tabs[i],
                  selected: controller.activeTabIndex == i,
                  badge: i == 2 ? controller.historyList.length : null,
                  onTap: () => controller.setTabIndex(i),
                ),
              ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: AppColors.pastelGradient,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 15,
                        color: AppColors.primaryDeep,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Tips Studio',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pilih frame, atur effect, lalu tekan tombol shutter besar untuk mulai sesi.',
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.45,
                      color: AppColors.inkSoft,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => controller.setTabIndex(3),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    _buildAvatar(controller),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.currentUser.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            controller.currentUser.tier,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AppColors.inkFaint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    const views = [
      PhotoBoothView(),
      LayoutManagerView(),
      HistoryEditorView(),
      AccountSettingsView(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.space): () {
              if (controller.activeTabIndex != 0 ||
                  controller.isAutoCapturing ||
                  controller.sessionExpired) {
                return;
              }
              controller.startAutoPhotoSession(() {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Sesi foto selesai. Strip siap disimpan ke galeri.',
                    ),
                  ),
                );
              });
            },
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: AppColors.background,
              appBar: wide ? null : _buildMobileAppBar(controller),
              body: AmbientBackground(
                child: SafeArea(
                  top: !wide,
                  bottom: false,
                  child: Row(
                    children: [
                      if (wide) _buildSideNavigation(controller),
                      Expanded(
                        child: Column(
                          children: [
                            if (wide) _buildDesktopHeader(controller),
                            Expanded(
                              child: IndexedStack(
                                index: controller.activeTabIndex,
                                children: views,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              bottomNavigationBar: wide
                  ? null
                  : Container(
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        border: Border(
                          top: BorderSide(color: AppColors.border),
                        ),
                      ),
                      child: NavigationBar(
                        selectedIndex: controller.activeTabIndex,
                        onDestinationSelected: controller.setTabIndex,
                        destinations: [
                          for (int i = 0; i < _tabs.length; i++)
                            NavigationDestination(
                              icon: Icon(_tabs[i].icon),
                              selectedIcon: i == 2
                                  ? Badge(
                                      label: Text(
                                        '${controller.historyList.length}',
                                        style: const TextStyle(fontSize: 9),
                                      ),
                                      child: Icon(_tabs[i].selectedIcon),
                                    )
                                  : Icon(_tabs[i].selectedIcon),
                              label: _tabs[i].label,
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _ShellTab {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String title;
  final String subtitle;

  const _ShellTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.title,
    required this.subtitle,
  });
}

class _SideNavTile extends StatelessWidget {
  final _ShellTab tab;
  final bool selected;
  final int? badge;
  final VoidCallback onTap;

  const _SideNavTile({
    required this.tab,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceMuted : Colors.transparent,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: selected ? AppColors.borderStrong : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? tab.selectedIcon : tab.icon,
                size: 20,
                color: selected ? AppColors.primaryDeep : AppColors.inkFaint,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tab.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
              ),
              if (badge != null && badge! > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary
                        : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '$badge',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : AppColors.primaryDeep,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
