import 'package:flutter/material.dart';
import '../main.dart';
import '../models/user_model.dart';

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

  @override
  Widget build(BuildContext context) {
    final controller = StudioControllerScope.of(context);
    final user = controller.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1140),
          child: Wrap(
            spacing: 20,
            runSpacing: 20,
            children: [
              // KIRI: DATA DIRI AKUN (GOOGLE / NOMOR TELEPON) & LOGOUT
              SizedBox(
                width: 620,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: const Color(0xFFD946EF),
                            child: Text(
                              user.avatarInitials,
                              style: const TextStyle(
                                fontSize: 20,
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0x33D946EF),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    user.tier,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFF5D0FE),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user.name,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  user.method,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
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
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: Text(_isEditing ? 'Batal' : 'Edit Profil'),
                          ),
                        ],
                      ),
                      const Divider(height: 32),
                      if (_isEditing) ...[
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap Member',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _phoneCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Telepon Terhubung',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () {
                            controller.updateProfileInfo(
                              name: _nameCtrl.text,
                              phone: _phoneCtrl.text,
                            );
                            setState(() => _isEditing = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Data profil akun berhasil diperbarui!',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('Simpan Perubahan Data Diri'),
                        ),
                      ] else ...[
                        _buildInfoTile(
                          icon: Icons.verified_user_outlined,
                          label: 'Metode Login Aktif',
                          value: user.method,
                        ),
                        _buildInfoTile(
                          icon: Icons.alternate_email,
                          label: 'Identitas Akun (Gmail / No. HP)',
                          value: user.identifier,
                        ),
                        _buildInfoTile(
                          icon: Icons.phone_iphone,
                          label: 'Nomor Handphone Terdaftar',
                          value: user.phoneBackup,
                        ),
                        _buildInfoTile(
                          icon: Icons.bar_chart_rounded,
                          label: 'Statistik Sesi Studio',
                          value:
                              '${controller.historyList.length} Sesi Foto • ${controller.layouts.length} Koleksi Layout',
                        ),
                      ],
                      const Divider(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Keluar dari Sesi Akun',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  'Kembali ke layar Login awal dengan animasi penutup kamera.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: controller.logout,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                            ),
                            icon: const Icon(Icons.logout),
                            label: const Text(
                              'Logout Akun',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // KANAN: SWITCH AKUN CEPAT (GOOGLE GMAIL / NOMOR TELEPON)
              SizedBox(
                width: 460,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Ganti Akun Cepat (Switch Account)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Simulasi berpindah akun antara login Google (Gmail) dan Nomor Handphone tanpa kehilangan history foto.',
                        style: TextStyle(fontSize: 12, color: Colors.white60),
                      ),
                      const SizedBox(height: 16),
                      ...controller.mockGoogleAccounts.map((acc) {
                        final isCurrent = user.identifier == acc.identifier;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () => controller.switchActiveAccount(acc),
                            tileColor: isCurrent
                                ? const Color(0x33D946EF)
                                : const Color(0xFF1F2937),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isCurrent
                                    ? const Color(0xFFD946EF)
                                    : Colors.white12,
                              ),
                            ),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFD946EF),
                              child: Text(
                                acc.avatarInitials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              acc.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              acc.identifier,
                              style: const TextStyle(fontSize: 11),
                            ),
                            trailing: isCurrent
                                ? const Chip(
                                    label: Text(
                                      'Aktif',
                                      style: TextStyle(fontSize: 10),
                                    ),
                                  )
                                : const Icon(Icons.swap_horiz),
                          ),
                        );
                      }),
                      ListTile(
                        onTap: () {
                          controller.switchActiveAccount(
                            const UserProfile(
                              name: 'Member Mobile (+62 813-7788-9900)',
                              method: 'Nomor Handphone (OTP SMS)',
                              identifier: '+62 813-7788-9900',
                              phoneBackup: '+62 813-7788-9900',
                              avatarInitials: 'HP',
                              tier: 'Verified Mobile Member',
                              joinDate: '10 Nov 2026',
                            ),
                          );
                        },
                        tileColor: const Color(0xFF1E1B4B),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: Color(0xFF6366F1)),
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF4F46E5),
                          child: Icon(Icons.smartphone, color: Colors.white),
                        ),
                        title: const Text(
                          'Simulasi Akun Nomor Telepon',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: const Text(
                          '+62 813-7788-9900 (OTP SMS)',
                          style: TextStyle(fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_right),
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

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2937),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFD946EF), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.white60),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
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