import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'package:bussines_intelligence/Models/user_model.dart';
import 'package:bussines_intelligence/main.dart';
import 'package:bussines_intelligence/theme/app_colors.dart';
import 'package:bussines_intelligence/theme/app_spacing.dart';

import 'components/ui_kit.dart';

class AuthView extends StatefulWidget {
  const AuthView({super.key});

  @override
  State<AuthView> createState() => _AuthViewState();
}

class _AuthViewState extends State<AuthView> {
  bool _isLoginMode = true;
  bool _useGoogleMethod = true;
  bool _otpSent = false;
  String _errorMessage = '';

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController(
    text: '8492',
  );

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _handleManualGoogleSubmit() {
    final controller = StudioControllerScope.of(context);
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorMessage = 'Masukkan alamat email Google (Gmail) yang valid.';
      });
      return;
    }

    final rawName = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : email.split('@').first.toUpperCase();
    final initials = rawName.length >= 2
        ? rawName.substring(0, 2).toUpperCase()
        : 'GM';

    controller.loginWithUser(
      UserProfile(
        name: rawName,
        method: 'Google Account (Gmail)',
        identifier: email,
        phoneBackup: '+62 812-9988-7766',
        avatarInitials: initials,
        tier: _isLoginMode ? 'Baroedak Pro Member' : 'New Baroedak Member',
        joinDate: '10 Nov 2026',
      ),
    );
  }

  void _handlePhoneSubmit() {
    final controller = StudioControllerScope.of(context);
    final phone = _phoneController.text.trim();
    if (phone.length < 8) {
      setState(() {
        _errorMessage = 'Masukkan nomor handphone aktif yang valid.';
      });
      return;
    }

    if (!_otpSent) {
      setState(() {
        _otpSent = true;
        _errorMessage = '';
      });
      return;
    }

    if (_otpController.text.trim().length < 4) {
      setState(() {
        _errorMessage = 'Kode OTP wajib diisi (minimal 4 digit).';
      });
      return;
    }

    final formatted = phone.startsWith('0')
        ? '+62 ${phone.substring(1)}'
        : '+62 $phone';
    final name = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Member ($formatted)';

    controller.loginWithUser(
      UserProfile(
        name: name,
        method: 'Nomor Handphone (OTP SMS)',
        identifier: formatted,
        phoneBackup: formatted,
        avatarInitials: 'HP',
        tier: 'Verified Mobile Member',
        joinDate: '10 Nov 2026',
      ),
    );
  }

  void _showGoogleAccountPickerModal() {
    final controller = StudioControllerScope.of(context);
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SoftCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSoft,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'G',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilih Akun Google',
                              style: Theme.of(ctx).textTheme.titleLarge,
                            ),
                            const Text(
                              'Simulasi OAuth untuk studio photobooth',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.inkFaint,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...controller.mockGoogleAccounts.map((acc) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            controller.loginWithUser(acc);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.surfaceMuted,
                                  child: Text(
                                    acc.avatarInitials,
                                    style: const TextStyle(
                                      color: AppColors.primaryDeep,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        acc.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                      Text(
                                        acc.identifier,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppColors.inkFaint,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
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
            ),
          ),
        );
      },
    );
  }

  Widget _buildMethodTile({
    required bool selected,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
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
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Icon(
                icon,
                size: 19,
                color: selected ? Colors.white : AppColors.inkSoft,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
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
          ],
        ),
      ),
    );
  }

  Widget _buildBrandPanel() {
    return SoftCard(
      padding: EdgeInsets.zero,
      gradient: const LinearGradient(
        colors: [Color(0xFFFFE4E6), Color(0xFFFCE7F3), Color(0xFFEDE9FE)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.35),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -30,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lavender.withValues(alpha: 0.16),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_rounded,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
                    const SizedBox(width: 11),
                    const Text(
                      'BAROEDAK',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.6,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                const Text(
                  'Momen manis,\njadi foto estetik.',
                  style: TextStyle(
                    fontSize: 36,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Photobooth pastel dengan frame lucu, effect modern, dan hasil cetak yang siap dibagikan.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.6,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    PillBadge(
                      label: 'Frame Pastel',
                      icon: Icons.auto_awesome_rounded,
                    ),
                    PillBadge(
                      label: 'Effect Modern',
                      icon: Icons.auto_fix_high_rounded,
                    ),
                    PillBadge(
                      label: 'Export PNG',
                      icon: Icons.download_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      _MiniPolaroid(
                        angle: -0.10,
                        offset: const Offset(-80, 16),
                        gradient: const [Color(0xFFFBCFE8), Color(0xFFC4B5FD)],
                        icon: Icons.favorite_rounded,
                      ),
                      _MiniPolaroid(
                        angle: 0.06,
                        offset: const Offset(64, -8),
                        gradient: const [Color(0xFF99F6E4), Color(0xFFBAE6FD)],
                        icon: Icons.auto_awesome_rounded,
                      ),
                      _MiniPolaroid(
                        angle: -0.02,
                        offset: const Offset(-6, 0),
                        gradient: const [Color(0xFFFDE68A), Color(0xFFFDA4AF)],
                        icon: Icons.camera_alt_rounded,
                        foreground: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.04, end: 0);
  }

  Widget _buildFormPanel() {
    final theme = Theme.of(context);
    return SoftCard(
          padding: const EdgeInsets.all(26),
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
                          _isLoginMode ? 'Selamat datang!' : 'Buat akun baru',
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _isLoginMode
                              ? 'Masuk untuk mulai sesi photobooth.'
                              : 'Daftar untuk menyimpan semua momen.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSoft,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        _ModeButton(
                          label: 'Login',
                          selected: _isLoginMode,
                          onTap: () => setState(() {
                            _isLoginMode = true;
                            _errorMessage = '';
                          }),
                        ),
                        _ModeButton(
                          label: 'Register',
                          selected: !_isLoginMode,
                          onTap: () => setState(() {
                            _isLoginMode = false;
                            _errorMessage = '';
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: _buildMethodTile(
                      selected: _useGoogleMethod,
                      title: 'Google / Gmail',
                      subtitle: 'Satu klik OAuth',
                      icon: Icons.alternate_email_rounded,
                      onTap: () => setState(() {
                        _useGoogleMethod = true;
                        _errorMessage = '';
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMethodTile(
                      selected: !_useGoogleMethod,
                      title: 'Nomor HP',
                      subtitle: 'Verifikasi OTP',
                      icon: Icons.smartphone_rounded,
                      onTap: () => setState(() {
                        _useGoogleMethod = false;
                        _errorMessage = '';
                      }),
                    ),
                  ),
                ],
              ),
              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.danger,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (!_isLoginMode) ...[
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    hintText: 'Contoh: Nadia Putri',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (_useGoogleMethod) ...[
                OutlinedButton.icon(
                  onPressed: _showGoogleAccountPickerModal,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.white,
                  ),
                  icon: Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: AppColors.ink,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'G',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  label: Text(
                    _isLoginMode
                        ? 'Masuk cepat dengan Google'
                        : 'Daftar dengan Google',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    StudioControllerScope.of(context).loginAsDemo();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.mintDeep,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: const Text('Coba Demo Sekarang • 1 Klik'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Langsung masuk dengan 3 sesi contoh di galeri. Tanpa setup.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('atau', style: theme.textTheme.bodySmall),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Gmail',
                    hintText: 'nama.anda@gmail.com',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                GradientButton(
                  label: _isLoginMode
                      ? 'Masuk dengan Gmail'
                      : 'Daftar Sekarang',
                  icon: Icons.login_rounded,
                  onPressed: _handleManualGoogleSubmit,
                ),
              ] else ...[
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Handphone (+62)',
                    hintText: '0812-8899-4421',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                  ),
                ),
                if (_otpSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _otpController,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Kode OTP',
                      hintText: 'Simulasi: 8492',
                      prefixIcon: Icon(Icons.lock_clock_rounded),
                      counterText: '',
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                GradientButton(
                  label: !_otpSent
                      ? 'Kirim Kode OTP'
                      : 'Verifikasi OTP & Masuk Studio',
                  icon: Icons.sms_outlined,
                  onPressed: _handlePhoneSubmit,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    size: 14,
                    color: AppColors.mintDeep,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Data sesi disimpan lokal di perangkat kamu.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
          ),
        )
        .animate(delay: 120.ms)
        .fadeIn(duration: 420.ms)
        .slideY(begin: 0.05, end: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 900;
                    if (!wide) {
                      return Column(
                        children: [
                          _buildBrandPanel(),
                          const SizedBox(height: 18),
                          _buildFormPanel(),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 11, child: _buildBrandPanel()),
                        const SizedBox(width: 20),
                        Expanded(flex: 10, child: _buildFormPanel()),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: selected ? AppColors.ink : AppColors.inkFaint,
          ),
        ),
      ),
    );
  }
}

class _MiniPolaroid extends StatelessWidget {
  final double angle;
  final Offset offset;
  final List<Color> gradient;
  final IconData icon;
  final bool foreground;

  const _MiniPolaroid({
    required this.angle,
    required this.offset,
    required this.gradient,
    required this.icon,
    this.foreground = false,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: offset,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: foreground ? 130 : 112,
          height: foreground ? 168 : 146,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: foreground ? 34 : 26,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: foreground ? 70 : 58,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
