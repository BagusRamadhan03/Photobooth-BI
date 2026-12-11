import 'package:flutter/material.dart';

import '../../main.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'photo_strip_renderer.dart';
import 'ui_kit.dart';

class EffectStudioSheet extends StatelessWidget {
  const EffectStudioSheet({super.key});

  static const _stickers = ['', '💖', '⭐', '🎀', '🍒', '✨', '🌷'];

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final activeFilter = controller.activeFilter;
    final latestShot =
        controller.capturedSlots.isNotEmpty ? controller.capturedSlots.last : null;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            eyebrow: 'Fine Tune',
            title: 'Effect Studio',
            subtitle:
                'Atur warna, tambahkan grain, light leak, dan sticker favoritmu.',
            trailing: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.matrix(
                      controller.currentActiveColorMatrix,
                    ),
                    child: latestShot?.imageBytes != null
                        ? Image.memory(
                            latestShot!.imageBytes!,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          )
                        : const SimulatedStudioPoseArtwork(
                            poseIndex: 1,
                            label: '',
                          ),
                  ),
                  if (activeFilter.overlayTint != Colors.transparent)
                    Container(color: activeFilter.overlayTint),
                  PhotoFinishOverlay(
                    grain: controller.grainEnabled,
                    vignette: controller.vignetteEnabled,
                    lightLeak: controller.lightLeakEnabled,
                  ),
                  if (controller.selectedSticker.isNotEmpty)
                    Positioned(
                      right: 16,
                      bottom: 12,
                      child: Text(
                        controller.selectedSticker,
                        style: const TextStyle(fontSize: 30),
                      ),
                    ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: PillBadge(
                      icon: Icons.auto_awesome_rounded,
                      label: activeFilter.name,
                      background: Colors.white.withValues(alpha: 0.9),
                      foreground: AppColors.primaryDeep,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Preset Effect',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: controller.resetFineTuneFilter,
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 106,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: controller.filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final filter = controller.filters[index];
                final selected = filter.id == controller.selectedFilterId;
                return GestureDetector(
                  onTap: () => controller.selectFilter(filter.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 96,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color:
                          selected ? AppColors.surfaceMuted : AppColors.surfaceSoft,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusMd),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                        width: selected ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ColorFiltered(
                                  colorFilter:
                                      ColorFilter.matrix(filter.buildColorMatrix()),
                                  child: latestShot?.imageBytes != null
                                      ? Image.memory(
                                          latestShot!.imageBytes!,
                                          fit: BoxFit.cover,
                                          gaplessPlayback: true,
                                        )
                                      : SimulatedStudioPoseArtwork(
                                          poseIndex: index % 6,
                                          label: '',
                                          compact: true,
                                        ),
                                ),
                                if (filter.overlayTint != Colors.transparent)
                                  Container(color: filter.overlayTint),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          filter.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                            color: selected
                                ? AppColors.primaryDeep
                                : AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Photo Finish',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _EffectChip(
                      label: 'Grain',
                      icon: Icons.grain_rounded,
                      selected: controller.grainEnabled,
                      onTap: () => controller.updatePhotoEffects(
                        grain: !controller.grainEnabled,
                      ),
                    ),
                    _EffectChip(
                      label: 'Vignette',
                      icon: Icons.vignette_rounded,
                      selected: controller.vignetteEnabled,
                      onTap: () => controller.updatePhotoEffects(
                        vignette: !controller.vignetteEnabled,
                      ),
                    ),
                    _EffectChip(
                      label: 'Light Leak',
                      icon: Icons.wb_sunny_outlined,
                      selected: controller.lightLeakEnabled,
                      onTap: () => controller.updatePhotoEffects(
                        lightLeak: !controller.lightLeakEnabled,
                      ),
                    ),
                    _EffectChip(
                      label: 'Tanggal',
                      icon: Icons.calendar_today_rounded,
                      selected: controller.timestampEnabled,
                      onTap: () => controller.updatePhotoEffects(
                        timestamp: !controller.timestampEnabled,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'Sticker',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _stickers.map((sticker) {
                    final selected = controller.selectedSticker == sticker;
                    return InkWell(
                      onTap: () => controller.selectSticker(sticker),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.surfaceMuted
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: selected ? 1.8 : 1,
                          ),
                        ),
                        child: Text(
                          sticker.isEmpty ? '∅' : sticker,
                          style: TextStyle(
                            fontSize: sticker.isEmpty ? 13 : 20,
                            color: AppColors.inkFaint,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _ToneSlider(
            label: 'Brightness',
            value: controller.brightnessAdjust,
            min: 60,
            max: 150,
            onChanged: (v) =>
                controller.updateFineTuneFilter(brightness: v),
          ),
          _ToneSlider(
            label: 'Contrast',
            value: controller.contrastAdjust,
            min: 60,
            max: 160,
            onChanged: (v) => controller.updateFineTuneFilter(contrast: v),
          ),
          _ToneSlider(
            label: 'Saturation',
            value: controller.saturationAdjust,
            min: 0,
            max: 200,
            onChanged: (v) => controller.updateFineTuneFilter(saturation: v),
          ),
          _ToneSlider(
            label: 'Sepia',
            value: controller.sepiaAdjust,
            min: 0,
            max: 100,
            onChanged: (v) => controller.updateFineTuneFilter(sepia: v),
          ),
          const SizedBox(height: 12),
          GradientButton(
            label: 'Selesai & Terapkan Effect',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _EffectChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _EffectChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceMuted : Colors.white,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? AppColors.primaryDeep : AppColors.inkFaint,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primaryDeep : AppColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToneSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  const _ToneSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
              Text(
                '${value.round()}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDeep,
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
