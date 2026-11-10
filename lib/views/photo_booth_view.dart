import 'package:flutter/material.dart';
import '../main.dart';
import 'components/photo_strip_renderer.dart';

class PhotoBoothView extends StatelessWidget {
  const PhotoBoothView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final activeLayout = controller.activeLayout;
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
              // KOLOM KIRI: VIEWFINDER KAMERA & PENGATURAN TIMER / DURASI
              SizedBox(
                width: 660,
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
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Live Studio Booth',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                'Pilih Layout, Filter, dan Durasi Sesi langsung dari studio ini.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white60,
                                ),
                              ),
                            ],
                          ),
                          OutlinedButton.icon(
                            onPressed: controller.cycleSimulatedPose,
                            icon: const Icon(Icons.refresh, size: 16),
                            label: Text(
                              'Pose #${controller.simulatedPoseIndex + 1}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      AspectRatio(
                        aspectRatio: 4 / 3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ColorFiltered(
                                colorFilter: ColorFilter.matrix(
                                  controller.currentActiveColorMatrix,
                                ),
                                child: SimulatedStudioPoseArtwork(
                                  poseIndex: controller.simulatedPoseIndex,
                                  label:
                                      'LIVE PREVIEW • POSE #${controller.simulatedPoseIndex + 1}',
                                ),
                              ),
                              if (activeFilter.overlayTint !=
                                  Colors.transparent)
                                Container(color: activeFilter.overlayTint),
                              Positioned(
                                top: 12,
                                left: 12,
                                right: 12,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${activeLayout.name} (${controller.capturedSlots.length}/${activeLayout.slots} Foto)',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xCCD946EF),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '${activeFilter.name} ${controller.selectedSticker}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (controller.countdownNumber != null)
                                Container(
                                  color: Colors.black54,
                                  alignment: Alignment.center,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${controller.countdownNumber}',
                                        style: const TextStyle(
                                          fontSize: 78,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const Text(
                                        'SIAPKAN POSE TERBAIKMU!',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (controller.flashEffect)
                                Container(color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            flex: 5,
                            child: FilledButton.icon(
                              onPressed: controller.isAutoCapturing
                                  ? null
                                  : () {
                                      controller.startAutoPhotoSession(() {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Sesi foto otomatis selesai! Klik "Simpan ke History" di panel kanan.',
                                            ),
                                          ),
                                        );
                                      });
                                    },
                              style: FilledButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                              ),
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                controller.isAutoCapturing
                                    ? 'Sedang Mengambil Foto...'
                                    : 'Mulai Foto Otomatis (${activeLayout.slots} Cut)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: OutlinedButton.icon(
                              onPressed: controller.isAutoCapturing
                                  ? null
                                  : controller.takeSingleManualShot,
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                              ),
                              icon: const Icon(Icons.camera, size: 18),
                              label: const Text('Jepret Manual'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            tooltip: 'Reset Jepretan',
                            onPressed: controller.isAutoCapturing ||
                                    controller.capturedSlots.isEmpty
                                ? null
                                : controller.clearCapturedSlots,
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          Container(
                            width: 300,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F2937),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '⏱️ Atur Timer & Durasi Sesi Foto',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Text(
                                      'Jeda Jepret:',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ...[3, 5, 10].map((sec) {
                                      final selected =
                                          controller.shotIntervalSec == sec;
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          label: Text('${sec}s'),
                                          selected: selected,
                                          onSelected: (_) =>
                                              controller.setShotInterval(sec),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Text(
                                      'Durasi Sesi:',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ...[5, 10, 15].map((min) {
                                      final selected =
                                          controller.sessionDurationMin == min;
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          label: Text('${min}m'),
                                          selected: selected,
                                          onSelected: (_) =>
                                              controller.setSessionDuration(min),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 300,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1F2937),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '✨ Pilih Cepat Layout & Effect',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  value: controller.selectedLayoutId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Layout Aktif',
                                    isDense: true,
                                  ),
                                  items: controller.layouts.map((l) {
                                    return DropdownMenuItem(
                                      value: l.id,
                                      child: Text(
                                        '${l.name} (${l.slots} Cut)',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) controller.selectLayout(val);
                                  },
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  value: controller.selectedFilterId,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Filter / Effect',
                                    isDense: true,
                                  ),
                                  items: controller.filters.map((f) {
                                    return DropdownMenuItem(
                                      value: f.id,
                                      child: Text(
                                        f.name,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) controller.selectFilter(val);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // KOLOM KANAN: LIVE PREVIEW HASIL CETAKAN STRIP & TOMBOL SIMPAN
              SizedBox(
                width: 460,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Live Hasil Cetakan Strip',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Mengikuti desain & posisi slot secara real-time',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white60,
                                ),
                              ),
                            ],
                          ),
                          Chip(
                            label: Text(
                              '${controller.capturedSlots.length}/${activeLayout.slots} Terisi',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF090D16),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: PhotoStripRenderer(
                          layout: activeLayout,
                          filter: activeFilter,
                          customColorMatrix:
                              controller.currentActiveColorMatrix,
                          photos: controller.capturedSlots,
                          stickerSymbol: controller.selectedSticker,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () {
                          final ok = controller.saveCurrentSessionToHistory();
                          if (!ok) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Ambil minimal 1 foto terlebih dahulu sebelum menyimpan ke History!',
                                ),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Foto berhasil disimpan ke Menu History Foto!',
                                ),
                              ),
                            );
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text(
                          'Selesai & Simpan ke History Foto',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => controller.setTabIndex(2),
                              icon: const Icon(Icons.upload_file, size: 16),
                              label: const Text(
                                'Import Desain',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => controller.setTabIndex(1),
                              icon: const Icon(Icons.tune, size: 16),
                              label: const Text(
                                'Atur Filter',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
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