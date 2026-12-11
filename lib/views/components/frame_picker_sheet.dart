import 'package:flutter/material.dart';

import 'package:bussines_intelligence/Models/filter_model.dart';
import 'package:bussines_intelligence/Models/history_model.dart';
import 'package:bussines_intelligence/Models/layout_model.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../components/photo_strip_renderer.dart';
import 'ui_kit.dart';

class FramePickerSheet extends StatelessWidget {
  const FramePickerSheet({super.key});

  void _openLayoutManager(BuildContext context) {
    Navigator.of(context).pop();
    StudioControllerScope.of(context).setTabIndex(1);
  }

  void _selectLayout(
    BuildContext context,
    StudioController controller,
    PhotoLayoutModel layout,
  ) {
    final messenger = ScaffoldMessenger.of(context);
    controller.selectLayout(layout.id);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Layout "${layout.name}" dipakai.'),
        action: SnackBarAction(
          label: 'Pakai sekarang',
          onPressed: () {
            controller.selectLayout(layout.id);
            controller.setTabIndex(0);
          },
        ),
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context, {
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.inkFaint,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _layoutGrid(
    BuildContext context,
    StudioController controller,
    List<PhotoLayoutModel> layouts,
    List<CapturedShotData> samplePhotos,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 680
            ? 4
            : constraints.maxWidth >= 480
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: layouts.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 224,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final layout = layouts[index];
            final selected = layout.id == controller.selectedLayoutId;
            return _LayoutCard(
              layout: layout,
              selected: selected,
              filter: controller.activeFilter,
              photos: samplePhotos,
              onTap: () => _selectLayout(context, controller, layout),
            );
          },
        );
      },
    );
  }

  Widget _emptyCustomState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.design_services_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Belum ada layout buatanmu',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Buat layout pertamamu, atur slot foto, lalu pakai langsung di sesi studio.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.45,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () => _openLayoutManager(context),
            icon: const Icon(Icons.add_rounded, size: 17),
            label: const Text('Buat layout'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final samplePhotos = controller.historyList.isNotEmpty
        ? controller.historyList.first.photos
        : StudioController.defaultSampleShots;
    final presets = controller.presetLayouts;
    final customs = controller.customLayouts;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            eyebrow: 'Frame Gallery',
            title: 'Pilih Layout Foto',
            subtitle:
                '${controller.allLayouts.length} layout tersedia. Pilih bawaan atau buatanmu sendiri.',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _openLayoutManager(context),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Buat'),
                ),
                const SizedBox(width: 6),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _sectionTitle(
            context,
            title: 'Bawaan',
            subtitle: '${presets.length} layout preset studio',
          ),
          _layoutGrid(context, controller, presets, samplePhotos),
          const SizedBox(height: 18),
          _sectionTitle(
            context,
            title: 'Layout Saya',
            subtitle: '${customs.length} layout custom tersimpan',
            trailing: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: FilledButton.tonalIcon(
                onPressed: () => _openLayoutManager(context),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.add_rounded, size: 15),
                label: const Text(
                  'Buat layout',
                  style: TextStyle(fontSize: 10.5),
                ),
              ),
            ),
          ),
          if (customs.isEmpty)
            _emptyCustomState(context)
          else
            _layoutGrid(context, controller, customs, samplePhotos),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _LayoutCard extends StatelessWidget {
  final PhotoLayoutModel layout;
  final bool selected;
  final PhotoFilterPreset filter;
  final List<CapturedShotData> photos;
  final VoidCallback onTap;

  const _LayoutCard({
    required this.layout,
    required this.selected,
    required this.filter,
    required this.photos,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('layout-card-${layout.id}'),
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceMuted : AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Center(
                    child: PhotoStripRenderer(
                      layout: layout,
                      filter: filter,
                      photos: photos,
                      compact: true,
                    ),
                  ),
                  if (layout.isCustom)
                    const Positioned(
                      top: 2,
                      left: 2,
                      child: PillBadge(
                        label: 'Custom',
                        icon: Icons.brush_rounded,
                        background: Colors.white,
                        foreground: AppColors.primaryDeep,
                      ),
                    ),
                  if (selected)
                    const Positioned(
                      top: 2,
                      right: 2,
                      child: CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.primary,
                        child: Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Text(
              layout.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                color: selected ? AppColors.primaryDeep : AppColors.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              selected
                  ? 'Dipakai • ${layout.slots} slot'
                  : '${layout.slots} slot • ${layout.accentTag}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9, color: AppColors.inkFaint),
            ),
          ],
        ),
      ),
    );
  }
}
