import 'package:flutter/material.dart';
import '../main.dart';
import 'components/photo_strip_renderer.dart';

class HistoryEditorView extends StatelessWidget {
  const HistoryEditorView({super.key});

  static const List<Color> _frameColorSwatches = [
    Color(0xFF18181B),
    Color(0xFFFFFFFF),
    Color(0xFFFDF2F8),
    Color(0xFFEDE9FE),
    Color(0xFF0F172A),
    Color(0xFFFEF08A),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final activeItem = controller.activeHistoryItem;
    final itemLayout = controller.layouts.firstWhere(
      (l) => l.id == activeItem.layoutId,
      orElse: () => controller.layouts.first,
    );
    final itemFilter = controller.filters.firstWhere(
      (f) => f.id == activeItem.filterId,
      orElse: () => controller.filters.first,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Wrap(
            spacing: 20,
            runSpacing: 20,
            children: [
              // KIRI: DAFTAR RIWAYAT SESI FOTO
              SizedBox(
                width: 440,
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
                      Text(
                        'History Foto (${controller.historyList.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Pilih sesi foto yang sudah selesai untuk mengedit ulang Filter, Layout, maupun Warna Frame.',
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                      const SizedBox(height: 16),
                      ...controller.historyList.map((item) {
                        final isSelected = item.id == activeItem.id;
                        final l = controller.layouts.firstWhere(
                          (x) => x.id == item.layoutId,
                          orElse: () => controller.layouts.first,
                        );
                        final f = controller.filters.firstWhere(
                          (x) => x.id == item.filterId,
                          orElse: () => controller.filters.first,
                        );

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () => controller.selectHistoryItem(item.id),
                            tileColor: isSelected
                                ? const Color(0x33D946EF)
                                : const Color(0xFF1F2937),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(
                                color: isSelected
                                    ? const Color(0xFFD946EF)
                                    : Colors.white12,
                              ),
                            ),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: ColorFiltered(
                                  colorFilter: ColorFilter.matrix(
                                    f.buildColorMatrix(),
                                  ),
                                  child: SimulatedStudioPoseArtwork(
                                    poseIndex: item.photos.first.poseIndex,
                                    label: '',
                                    compact: true,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              '${l.name} • ${f.name}\n${item.timestamp}',
                              style: const TextStyle(fontSize: 11),
                            ),
                            isThreeLine: true,
                            trailing: const Icon(Icons.chevron_right),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              // KANAN: PANEL RE-EDITOR HISTORY
              SizedBox(
                width: 680,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      SizedBox(
                        width: 280,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF090D16),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: PhotoStripRenderer(
                            layout: itemLayout,
                            filter: itemFilter,
                            photos: activeItem.photos,
                            frameColorOverride: activeItem.customFrameColor,
                            stickerSymbol: activeItem.sticker,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 330,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'POST-SESSION STUDIO EDITOR',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFD946EF),
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              activeItem.title,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: itemLayout.id,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: '1. Ubah Layout Foto',
                                border: OutlineInputBorder(),
                              ),
                              items: controller.layouts.map((l) {
                                return DropdownMenuItem(
                                  value: l.id,
                                  child: Text(
                                    '${l.name} (${l.slots} Slot)',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  final chosen = controller.layouts
                                      .firstWhere((l) => l.id == val);
                                  controller.updateHistoryItem(
                                    activeItem.id,
                                    layoutId: val,
                                    customFrameColor: chosen.frameColor,
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              '2. Ubah Filter / Effect Foto:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: controller.filters.map((f) {
                                return ChoiceChip(
                                  label: Text(
                                    f.name,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  selected: activeItem.filterId == f.id,
                                  onSelected: (_) =>
                                      controller.updateHistoryItem(
                                    activeItem.id,
                                    filterId: f.id,
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              '3. Warna Latar Frame:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: _frameColorSwatches.map((color) {
                                final isSelected =
                                    activeItem.customFrameColor.value ==
                                        color.value;
                                return GestureDetector(
                                  onTap: () => controller.updateHistoryItem(
                                    activeItem.id,
                                    customFrameColor: color,
                                  ),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected
                                            ? const Color(0xFFD946EF)
                                            : Colors.white38,
                                        width: isSelected ? 3 : 1,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              '4. Stiker Sudut:',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              children: ['✨', '💖', '🎀', '🍒', '👑'].map((stk) {
                                return ChoiceChip(
                                  label: Text(stk),
                                  selected: activeItem.sticker == stk,
                                  onSelected: (_) =>
                                      controller.updateHistoryItem(
                                    activeItem.id,
                                    sticker: stk,
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Cetakan "${activeItem.title}" siap diekspor sebagai PNG Resolusi Tinggi!',
                                      ),
                                    ),
                                  );
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF10B981),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                ),
                                icon: const Icon(Icons.download_rounded),
                                label: const Text(
                                  'Simpan & Export Cetakan PNG',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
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
      ),
    );
  }
}