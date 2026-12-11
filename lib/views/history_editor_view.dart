import 'package:flutter/material.dart';

import 'package:bussines_intelligence/Models/filter_model.dart';
import 'package:bussines_intelligence/Models/history_model.dart';
import 'package:bussines_intelligence/Models/layout_model.dart';
import 'package:bussines_intelligence/data/background_presets.dart';
import 'package:bussines_intelligence/main.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'components/photo_strip_renderer.dart';
import 'components/ui_kit.dart';

class HistoryEditorView extends StatelessWidget {
  const HistoryEditorView({super.key});

  void _showDeleteDialog(
    BuildContext context,
    StudioController controller,
    PhotoHistoryItem item,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SoftCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                    size: 34,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Hapus sesi ini?',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '"${item.title}" akan dihapus dari galeri. Tindakan ini tidak bisa dibatalkan.',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            controller.deleteHistoryItem(item.id);
                          },
                          child: const Text('Hapus'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showClearDialog(BuildContext context, StudioController controller) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SoftCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.delete_sweep_outlined,
                    color: AppColors.danger,
                    size: 34,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Hapus semua galeri?',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${controller.historyList.length} sesi foto akan dihapus permanen.',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            controller.clearHistory();
                          },
                          child: const Text('Hapus Semua'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);

    if (controller.historyList.isEmpty) {
      return EmptyState(
        icon: Icons.photo_library_outlined,
        title: 'Galeri masih kosong',
        message: 'Sesi foto yang kamu simpan akan muncul di sini dengan rapi, lengkap dengan frame dan effect-nya.',
        actionLabel: 'Mulai Foto Sekarang',
        onAction: () => controller.setTabIndex(0),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1280),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Galeri Kenangan',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        Text(
                          '${controller.historyList.length} sesi tersimpan • tap untuk lihat & edit',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showClearDialog(context, controller),
                    icon: const Icon(Icons.delete_sweep_outlined, size: 16),
                    label: const Text('Hapus Semua'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1100
                      ? 4
                      : constraints.maxWidth >= 800
                      ? 3
                      : constraints.maxWidth >= 520
                      ? 2
                      : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.historyList.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisExtent: columns == 1 ? 390 : 370,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                    ),
                    itemBuilder: (context, index) {
                      final item = controller.historyList[index];
                      final layout = controller.allLayouts.firstWhere(
                        (l) => l.id == item.layoutId,
                        orElse: () => controller.allLayouts.first,
                      );
                      final filter = controller.filters.firstWhere(
                        (f) => f.id == item.filterId,
                        orElse: () => controller.filters.first,
                      );
                      final backgroundLabel =
                          item.cameraMode.usesVirtualBackground
                          ? BackgroundPresets.byId(item.backgroundId).name
                          : 'Tanpa BG';

                      return SoftCard(
                        padding: EdgeInsets.zero,
                        onTap: () => showSoftSheet(
                          context: context,
                          builder: (_) => _HistoryDetailSheet(itemId: item.id),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.surfaceSoft,
                                      AppColors.surfaceLavender,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(AppSpacing.radiusLg),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: PhotoStripRenderer(
                                        layout: layout,
                                        filter: filter,
                                        photos: item.photos,
                                        frameColorOverride:
                                            item.customFrameColor,
                                        stickerSymbol: item.sticker,
                                        compact: true,
                                      ),
                                    ),
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: PillBadge(
                                        icon: Icons.photo_rounded,
                                        label: '${item.photos.length} foto',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                14,
                                12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${layout.name} • ${filter.name}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppColors.inkFaint,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.wallpaper_rounded,
                                        size: 10,
                                        color: AppColors.primaryDeep,
                                      ),
                                      const SizedBox(width: 3),
                                      Expanded(
                                        child: Text(
                                          '${item.cameraMode.title} • $backgroundLabel',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primaryDeep,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 9),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: FilledButton.tonal(
                                          onPressed: () => showSoftSheet(
                                            context: context,
                                            builder: (_) => _HistoryDetailSheet(
                                              itemId: item.id,
                                            ),
                                          ),
                                          style: FilledButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                            ),
                                          ),
                                          child: const Text(
                                            'Buka',
                                            style: TextStyle(fontSize: 11),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        tooltip: 'Hapus sesi',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _showDeleteDialog(
                                          context,
                                          controller,
                                          item,
                                        ),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryDetailSheet extends StatefulWidget {
  final String itemId;

  const _HistoryDetailSheet({required this.itemId});

  @override
  State<_HistoryDetailSheet> createState() => _HistoryDetailSheetState();
}

class _HistoryDetailSheetState extends State<_HistoryDetailSheet> {
  final GlobalKey _stripBoundaryKey = GlobalKey();
  bool _isSaving = false;

  Future<void> _export(String title) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final result = await PhotoStripRenderer.captureAndSaveStripToFolder(
        boundaryKey: _stripBoundaryKey,
        baseFileName: title,
      );
      if (!mounted) return;
      if (result.completed) {
        if (result.isWebDownload) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Cetakan "$title" berhasil diunduh.')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Cetakan "$title" berhasil disimpan.')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Export dibatalkan. Cetakan tidak tersimpan.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan cetakan: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showPhotoLightbox({
    required CapturedShotData shot,
    required PhotoFilterPreset filter,
    required int shotNumber,
    required String sessionTitle,
  }) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$sessionTitle • Foto #$shotNumber',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppSpacing.radiusLg),
                    ),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColorFiltered(
                            colorFilter: ColorFilter.matrix(
                              filter.buildColorMatrix(),
                            ),
                            child: shot.imageBytes != null
                                ? Image.memory(
                                    shot.imageBytes!,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                  )
                                : SimulatedStudioPoseArtwork(
                                    poseIndex: shot.poseIndex,
                                    label: shot.label,
                                  ),
                          ),
                          if (filter.overlayTint != Colors.transparent)
                            Container(color: filter.overlayTint),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final item = controller.historyList.firstWhere(
      (h) => h.id == widget.itemId,
      orElse: () => controller.historyList.first,
    );
    final layout = controller.allLayouts.firstWhere(
      (l) => l.id == item.layoutId,
      orElse: () => controller.allLayouts.first,
    );
    final filter = controller.filters.firstWhere(
      (f) => f.id == item.filterId,
      orElse: () => controller.filters.first,
    );
    final backgroundLabel = item.cameraMode.usesVirtualBackground
        ? BackgroundPresets.byId(item.backgroundId).name
        : 'Tanpa BG';

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            eyebrow: 'Session Detail',
            title: item.title,
            subtitle:
                '${layout.name} • ${filter.name} • ${item.cameraMode.title} '
                '($backgroundLabel) • ${item.timestamp}',
            trailing: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final split = constraints.maxWidth >= 620;
              final preview = Container(
                height: 440,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                  border: Border.all(color: AppColors.border),
                ),
                child: RepaintBoundary(
                  key: _stripBoundaryKey,
                  child: PhotoStripRenderer(
                    layout: layout,
                    filter: filter,
                    photos: item.photos,
                    frameColorOverride: item.customFrameColor,
                    stickerSymbol: item.sticker,
                  ),
                ),
              );
              final controls = _buildControls(controller, item, layout, filter);
              if (split) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 320, child: preview),
                    const SizedBox(width: 18),
                    Expanded(child: controls),
                  ],
                );
              }
              return Column(
                children: [preview, const SizedBox(height: 16), controls],
              );
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Foto Sesi Ini',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: item.photos.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 4 / 3,
            ),
            itemBuilder: (context, idx) {
              final shot = item.photos[idx];
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  _showPhotoLightbox(
                    shot: shot,
                    filter: filter,
                    shotNumber: idx + 1,
                    sessionTitle: item.title,
                  );
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColorFiltered(
                        colorFilter: ColorFilter.matrix(
                          filter.buildColorMatrix(),
                        ),
                        child: shot.imageBytes != null
                            ? Image.memory(
                                shot.imageBytes!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                              )
                            : SimulatedStudioPoseArtwork(
                                poseIndex: shot.poseIndex,
                                label: '',
                                compact: true,
                              ),
                      ),
                      if (filter.overlayTint != Colors.transparent)
                        Container(color: filter.overlayTint),
                      Positioned(
                        left: 5,
                        bottom: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildControls(
    StudioController controller,
    PhotoHistoryItem item,
    PhotoLayoutModel layout,
    PhotoFilterPreset filter,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Ganti Layout',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                key: ValueKey(layout.id),
                initialValue: layout.id,
                isExpanded: true,
                decoration: const InputDecoration(isDense: true),
                items: controller.allLayouts.map((l) {
                  return DropdownMenuItem(
                    value: l.id,
                    child: Text(
                      '${l.name} (${l.slots} slot)',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    final chosen = controller.allLayouts.firstWhere(
                      (l) => l.id == val,
                    );
                    controller.updateHistoryItem(
                      item.id,
                      layoutId: val,
                      customFrameColor: chosen.frameColor,
                    );
                  }
                },
              ),
              const SizedBox(height: 14),
              const Text(
                'Ganti Effect',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: controller.filters.map((f) {
                  return ChoiceChip(
                    label: Text(f.name, style: const TextStyle(fontSize: 10)),
                    selected: item.filterId == f.id,
                    onSelected: (_) =>
                        controller.updateHistoryItem(item.id, filterId: f.id),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GradientButton(
          label: _isSaving ? 'Menyimpan...' : 'Simpan & Export PNG',
          icon: Icons.download_rounded,
          gradient: const LinearGradient(
            colors: [AppColors.mintDeep, AppColors.sky],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          onPressed: _isSaving ? null : () => _export(item.title),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            controller.loadHistorySessionForRetake(item.id);
            Navigator.of(context).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Sesi dimuat ke studio. Pilih slot yang ingin difoto ulang.',
                ),
              ),
            );
          },
          icon: const Icon(Icons.replay_rounded, size: 18),
          label: const Text('Foto Ulang Sesi Ini'),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            controller.deleteHistoryItem(item.id);
          },
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 17,
            color: AppColors.danger,
          ),
          label: const Text(
            'Hapus Sesi Ini',
            style: TextStyle(color: AppColors.danger),
          ),
        ),
      ],
    );
  }
}
