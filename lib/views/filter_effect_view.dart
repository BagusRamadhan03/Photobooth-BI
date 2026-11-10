import 'package:flutter/material.dart';
import '../main.dart';
import 'components/photo_strip_renderer.dart';

class FilterEffectView extends StatelessWidget {
  const FilterEffectView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final activeFilter = controller.activeFilter;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Wrap(
            spacing: 20,
            runSpacing: 20,
            children: [
              // KIRI: GALERI PRESET FILTER
              SizedBox(
                width: 640,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Menu Filter & Effect Kamera',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pilih preset tone studio atau atur slider pencahayaan di panel sebelah kanan.',
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                      const SizedBox(height: 16),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: controller.filters.length,
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 310,
                          mainAxisExtent: 105,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemBuilder: (context, index) {
                          final f = controller.filters[index];
                          final isSelected =
                              controller.selectedFilterId == f.id;
                          return InkWell(
                            onTap: () => controller.selectFilter(f.id),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0x33D946EF)
                                    : const Color(0xFF1F2937),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFD946EF)
                                      : Colors.white12,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                      width: 68,
                                      height: 68,
                                      child: ColorFiltered(
                                        colorFilter: ColorFilter.matrix(
                                          f.buildColorMatrix(),
                                        ),
                                        child: const SimulatedStudioPoseArtwork(
                                          poseIndex: 0,
                                          label: '',
                                          compact: true,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                f.name,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white10,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                f.badge,
                                                style: const TextStyle(
                                                  fontSize: 9,
                                                  color: Color(0xFFF5D0FE),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          f.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.white60,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // KANAN: SLIDER FINE-TUNING & PEMILIH STIKER SUDUT
              SizedBox(
                width: 480,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kustomisasi Tone & Stiker',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed: controller.resetFineTuneFilter,
                            child: const Text('Reset Default'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AspectRatio(
                        aspectRatio: 4 / 3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColorFiltered(
                                colorFilter: ColorFilter.matrix(
                                  controller.currentActiveColorMatrix,
                                ),
                                child: const SimulatedStudioPoseArtwork(
                                  poseIndex: 1,
                                  label: 'PREVIEW FILTER STUDIO',
                                ),
                              ),
                              if (activeFilter.overlayTint !=
                                  Colors.transparent)
                                Container(color: activeFilter.overlayTint),
                              Positioned(
                                right: 12,
                                bottom: 10,
                                child: Text(
                                  controller.selectedSticker,
                                  style: const TextStyle(fontSize: 28),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildToneSlider(
                        label: 'Brightness (Kecerahan)',
                        value: controller.brightnessAdjust,
                        min: 60,
                        max: 150,
                        onChanged: (v) =>
                            controller.updateFineTuneFilter(brightness: v),
                      ),
                      _buildToneSlider(
                        label: 'Contrast (Kontras)',
                        value: controller.contrastAdjust,
                        min: 60,
                        max: 160,
                        onChanged: (v) =>
                            controller.updateFineTuneFilter(contrast: v),
                      ),
                      _buildToneSlider(
                        label: 'Saturation (Ketajaman Warna)',
                        value: controller.saturationAdjust,
                        min: 0,
                        max: 200,
                        onChanged: (v) =>
                            controller.updateFineTuneFilter(saturation: v),
                      ),
                      _buildToneSlider(
                        label: 'Warm Vintage Sepia',
                        value: controller.sepiaAdjust,
                        min: 0,
                        max: 100,
                        onChanged: (v) =>
                            controller.updateFineTuneFilter(sepia: v),
                      ),
                      const Divider(height: 24),
                      const Text(
                        'Pilih Stiker Sudut Frame:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: ['✨', '💖', '🎀', '🍒', '👑', '🦋', '🔥']
                            .map((stk) {
                          final selected = controller.selectedSticker == stk;
                          return ChoiceChip(
                            label: Text(
                              stk,
                              style: const TextStyle(fontSize: 16),
                            ),
                            selected: selected,
                            onSelected: (_) => controller.selectSticker(stk),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToneSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12)),
            Text(
              '${value.round()}%',
              style: const TextStyle(
                fontSize: 12,
                fontFamily: 'monospace',
                color: Color(0xFFF5D0FE),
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
    );
  }
}