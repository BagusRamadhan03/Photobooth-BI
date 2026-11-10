import 'package:flutter/material.dart';
import '../main.dart';
import 'photo_booth_view.dart';
import 'filter_effect_view.dart';
import 'layout_manager_view.dart';
import 'history_editor_view.dart';
import 'account_settings_view.dart';

class MainShellView extends StatelessWidget {
  const MainShellView({super.key});

  String _formatRemainingTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    const views = [
      PhotoBoothView(),
      FilterEffectView(),
      LayoutManagerView(),
      HistoryEditorView(),
      AccountSettingsView(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: const LinearGradient(
                  colors: [Color(0xFFD946EF), Color(0xFF6366F1)],
                ),
              ),
              child:
                  const Icon(Icons.camera_alt, size: 20, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SnapStudio Photobooth (MVC)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    '${controller.currentUser.name} • ${controller.currentUser.identifier}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.white60),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1F2937),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, size: 15, color: Colors.amber),
                const SizedBox(width: 5),
                Text(
                  _formatRemainingTime(controller.sessionRemainingSec),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.amberAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Logout / Keluar Studio',
            onPressed: controller.logout,
            icon: const Icon(Icons.logout, color: Colors.redAccent),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: controller.activeTabIndex,
        children: views,
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF111827),
        selectedIndex: controller.activeTabIndex,
        onDestinationSelected: controller.setTabIndex,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt),
            label: 'Menu Foto',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Filter/Effect',
          ),
          const NavigationDestination(
            icon: Icon(Icons.dashboard_customize_outlined),
            selectedIcon: Icon(Icons.dashboard_customize),
            label: 'Layout Foto',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('${controller.historyList.length}'),
              child: const Icon(Icons.history_outlined),
            ),
            selectedIcon: Badge(
              label: Text('${controller.historyList.length}'),
              child: const Icon(Icons.history),
            ),
            label: 'History Foto',
          ),
          const NavigationDestination(
            icon: Icon(Icons.manage_accounts_outlined),
            selectedIcon: Icon(Icons.manage_accounts),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}