import 'package:flutter/material.dart';

import '../../Models/camera_mode.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'ui_kit.dart';

/// Pemilih mode kamera yang selalu terlihat di panel studio.
class CameraModeSelector extends StatelessWidget {
  const CameraModeSelector({
    super.key,
    required this.value,
    required this.onChanged,
    required this.isBackgroundSupported,
  });

  final CameraMode value;
  final ValueChanged<CameraMode> onChanged;
  final bool isBackgroundSupported;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(
              Icons.tune_rounded,
              size: 14,
              color: AppColors.primaryDeep,
            ),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'Mode Kamera',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            PillBadge(
              icon: isBackgroundSupported
                  ? Icons.auto_awesome_rounded
                  : Icons.lock_outline_rounded,
              label: isBackgroundSupported ? 'ML Kit AI' : 'Android / iOS',
              background: AppColors.surfaceMuted,
              foreground: AppColors.primaryDeep,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ModeTile(
                key: ValueKey(
                  'camera-mode-${CameraMode.withoutBackground.storageValue}',
                ),
                mode: CameraMode.withoutBackground,
                selected: value == CameraMode.withoutBackground,
                onTap: () => onChanged(CameraMode.withoutBackground),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ModeTile(
                key: ValueKey(
                  'camera-mode-${CameraMode.withBackground.storageValue}',
                ),
                mode: CameraMode.withBackground,
                selected: value == CameraMode.withBackground,
                enabled: isBackgroundSupported,
                onTap: () => onChanged(CameraMode.withBackground),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          isBackgroundSupported
              ? value.description
              : 'Mode background butuh perangkat Android/iOS. '
                    'Di platform ini foto tetap memakai latar asli.',
          style: const TextStyle(
            fontSize: 9.5,
            height: 1.35,
            color: AppColors.inkFaint,
          ),
        ),
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    super.key,
    required this.mode,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final CameraMode mode;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = selected ? AppColors.primary : AppColors.inkFaint;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceMuted : AppColors.surfaceSoft,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : AppColors.surfaceMuted.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  mode.icon,
                  size: 17,
                  color: selected ? Colors.white : AppColors.inkSoft,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: selected ? AppColors.ink : AppColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 10,
                          color: accent,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            enabled ? mode.shortLabel : 'Tidak tersedia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w600,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
