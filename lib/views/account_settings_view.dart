import 'package:flutter/material.dart';

import 'package:bussines_intelligence/Models/user_model.dart';
import 'package:bussines_intelligence/theme/app_colors.dart';
import 'package:bussines_intelligence/theme/app_spacing.dart';
import 'package:bussines_intelligence/main.dart';
import 'components/ui_kit.dart';

class AccountSettingsView extends StatefulWidget {
  const AccountSettingsView({super.key});

  @override
  State<AccountSettingsView> createState() => _AccountSettingsViewState();
}

class _AccountSettingsViewState extends State<AccountSettingsView> {
  bool _isEditing = false;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _confirmLogout(StudioController controller) {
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
                    Icons.logout_rounded,
                    color: AppColors.danger,
                    size: 34,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Keluar dari studio?',
                    textAlign: TextAlign.center,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sesi akan ditutup dan kamu kembali ke layar login.',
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
                            controller.logout();
                          },
                          child: const Text('Keluar'),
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

  Widget _buildProfile(StudioController controller) {
    final user = controller.currentUser;
    final totalPhotos = controller.historyList.fold<int>(
      0,
      (sum, item) => sum + item.photos.length,
    );

    return SoftCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: const BoxDecoration(
              gradient: AppColors.pastelGradient,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radiusLg),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    user.avatarInitials,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PillBadge(
                        label: user.tier,
                        icon: Icons.workspace_premium_rounded,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        user.identifier,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      _isEditing = !_isEditing;
                      _nameCtrl.text = user.name;
                      _phoneCtrl.text = user.phoneBackup;
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.6),
                  ),
                  icon: Icon(
                    _isEditing ? Icons.close_rounded : Icons.edit_outlined,
                    size: 15,
                  ),
                  label: Text(_isEditing ? 'Batal' : 'Edit'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _StatItem(
                      label: 'Sesi',
                      value: '${controller.historyList.length}',
                      icon: Icons.photo_library_rounded,
                    ),
                    _StatItem(
                      label: 'Layout',
                      value: '${controller.allLayouts.length}',
                      icon: Icons.dashboard_customize_rounded,
                    ),
                    _StatItem(
                      label: 'Foto',
                      value: '$totalPhotos',
                      icon: Icons.camera_alt_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_isEditing) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Telepon',
                      prefixIcon: Icon(Icons.phone_iphone_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GradientButton(
                    label: 'Simpan Perubahan',
                    icon: Icons.check_rounded,
                    onPressed: () {
                      controller.updateProfileInfo(
                        name: _nameCtrl.text,
                        phone: _phoneCtrl.text,
                      );
                      setState(() => _isEditing = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profil berhasil diperbarui.'),
                        ),
                      );
                    },
                  ),
                ] else ...[
                  _InfoTile(
                    icon: Icons.verified_user_outlined,
                    label: 'Metode Login',
                    value: user.method,
                  ),
                  _InfoTile(
                    icon: Icons.alternate_email_rounded,
                    label: 'Identitas Akun',
                    value: user.identifier,
                  ),
                  _InfoTile(
                    icon: Icons.phone_iphone_rounded,
                    label: 'Nomor Terhubung',
                    value: user.phoneBackup,
                  ),
                  _InfoTile(
                    icon: Icons.calendar_today_rounded,
                    label: 'Bergabung Sejak',
                    value: user.joinDate,
                  ),
                ],
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Keluar dari Sesi',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              'Kembali ke layar login dengan animasi shutter.',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _confirmLogout(controller),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: BorderSide(
                            color: AppColors.danger.withValues(alpha: 0.35),
                          ),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('Logout'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuide() {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            eyebrow: 'Panduan',
            title: 'Cara Pakai Studio',
            subtitle: 'Tiga langkah simpel untuk hasil foto terbaik.',
          ),
          const SizedBox(height: 16),
          const _GuideStep(
            number: '1',
            title: 'Pilih frame & effect',
            description:
                'Buka Studio, tap kartu Frame atau Effect untuk memilih gaya favoritmu.',
            icon: Icons.dashboard_customize_rounded,
          ),
          const _GuideStep(
            number: '2',
            title: 'Ambil foto',
            description:
                'Tekan shutter besar. Countdown akan berjalan otomatis sesuai jumlah slot.',
            icon: Icons.camera_alt_rounded,
          ),
          const _GuideStep(
            number: '3',
            title: 'Simpan & bagikan',
            description:
                'Simpan ke galeri, export PNG, atau foto ulang slot tertentu dengan tap nomor.',
            icon: Icons.download_rounded,
            last: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchAccount(StudioController controller) {
    final user = controller.currentUser;
    final accounts = <UserProfile>[
      ...controller.mockGoogleAccounts,
      const UserProfile(
        name: 'Member Mobile',
        method: 'Nomor Handphone (OTP SMS)',
        identifier: '+62 813-7788-9900',
        phoneBackup: '+62 813-7788-9900',
        avatarInitials: 'HP',
        tier: 'Verified Mobile Member',
        joinDate: '10 Nov 2026',
      ),
    ];

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Ganti Akun',
            subtitle: 'Pindah akun tanpa kehilangan galeri foto.',
          ),
          const SizedBox(height: 14),
          ...accounts.map((account) {
            final current = user.identifier == account.identifier;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color:
                    current ? AppColors.surfaceMuted : AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: InkWell(
                  onTap: () {
                    if (!current) {
                      controller.switchActiveAccount(account);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Beralih ke ${account.name}.')),
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor:
                              current ? AppColors.primary : Colors.white,
                          child: Text(
                            account.avatarInitials,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color:
                                  current ? Colors.white : AppColors.inkSoft,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                account.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                account.identifier,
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
                        if (current)
                          const PillBadge(
                            label: 'Aktif',
                            icon: Icons.check_rounded,
                            background: AppColors.primary,
                            foreground: Colors.white,
                          )
                        else
                          const Icon(
                            Icons.swap_horiz_rounded,
                            size: 18,
                            color: AppColors.inkFaint,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 900;
              final left = Column(
                children: [
                  _buildProfile(controller),
                ],
              );
              final right = Column(
                children: [
                  _buildGuide(),
                  const SizedBox(height: 14),
                  _buildSwitchAccount(controller),
                ],
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 11, child: left),
                    const SizedBox(width: 16),
                    Expanded(flex: 9, child: right),
                  ],
                );
              }
              return Column(
                children: [
                  left,
                  const SizedBox(height: 14),
                  right,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: AppColors.primaryDeep),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: AppColors.inkFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: AppColors.primaryDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.inkFaint,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final String number;
  final String title;
  final String description;
  final IconData icon;
  final bool last;

  const _GuideStep({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  number,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              if (!last)
                Container(
                  width: 2,
                  height: 26,
                  color: AppColors.border,
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 13, color: AppColors.primaryDeep),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.5,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
