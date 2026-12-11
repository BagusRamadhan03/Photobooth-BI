import 'package:flutter/material.dart';

import '../../Models/background_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';

/// Galeri background virtual, termasuk opsi kembali ke latar asli.
class BackgroundPicker extends StatelessWidget {
  const BackgroundPicker({
    super.key,
    required this.backgrounds,
    required this.selectedId,
    required this.onSelected,
  });

  final List<PhotoBackgroundPreset> backgrounds;
  final String selectedId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.wallpaper_rounded,
              size: 13,
              color: AppColors.primaryDeep,
            ),
            const SizedBox(width: 5),
            const Expanded(
              child: Text(
                'Pilih Background',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              '${backgrounds.length} tema lokal',
              style: const TextStyle(fontSize: 8.5, color: AppColors.inkFaint),
            ),
          ],
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: backgrounds.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 7),
            itemBuilder: (context, index) {
              if (index == 0) {
                return _BackgroundTile(
                  key: const ValueKey('background-option-none'),
                  label: 'Tanpa BG',
                  selected: false,
                  accent: AppColors.inkSoft,
                  onTap: () => onSelected(null),
                  preview: Container(
                    color: AppColors.surfaceSoft,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.block_rounded,
                      size: 22,
                      color: AppColors.inkFaint,
                    ),
                  ),
                );
              }
              final preset = backgrounds[index - 1];
              return _BackgroundTile(
                key: ValueKey('background-option-${preset.id}'),
                label: preset.name,
                selected: preset.id == selectedId,
                accent: preset.accent,
                onTap: () => onSelected(preset.id),
                preview: Image.asset(
                  preset.assetPath,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return ColoredBox(
                      color: preset.accent.withValues(alpha: 0.3),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BackgroundTile extends StatelessWidget {
  const _BackgroundTile({
    super.key,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    required this.preview,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 76,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceMuted : AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox.expand(child: preview),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 9,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 2),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected
                          ? AppColors.primaryDeep
                          : AppColors.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
