import 'package:flutter/material.dart';
import '../main.dart';
import '../models/user_model.dart';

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
  final TextEditingController _otpController =
      TextEditingController(text: '8492');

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
        tier: _isLoginMode ? 'SnapStudio Pro Member' : 'New Studio Member',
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

    final formatted =
        phone.startsWith('0') ? '+62 ${phone.substring(1)}' : '+62 $phone';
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
        return AlertDialog(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.white.withOpacity(0.15)),
          ),
          title: const Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: Colors.white,
                child: Text(
                  'G',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pilih Akun Google (OAuth)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: controller.mockGoogleAccounts.map((acc) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: ListTile(
                    tileColor: const Color(0xFF1E293B),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                      '${acc.identifier}\n${acc.tier}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      controller.loginWithUser(acc);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF111827).withOpacity(0.9),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Wrap(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFFC026D3),
                            Color(0xFF7E22CE),
                            Color(0xFF3730A3),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.camera_enhance, color: Colors.white),
                              SizedBox(width: 8),
                              Text(
                                'SNAPSTUDIO PHOTOBOOTH • MVC ARCHITECTURE',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Abadikan Momen Seru Gaya Studio Korea.',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Login cepat dengan Akun Google (Gmail) atau Nomor Handphone (OTP), import desain frame sendiri, atur tata letak slot foto, dan edit ulang di History.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _isLoginMode
                                          ? 'Masuk ke SnapStudio'
                                          : 'Daftar Akun Baru',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Pilih metode autentikasi Gmail atau Nomor Handphone',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(
                                    value: true,
                                    label: Text('Login'),
                                  ),
                                  ButtonSegment(
                                    value: false,
                                    label: Text('Register'),
                                  ),
                                ],
                                selected: {_isLoginMode},
                                onSelectionChanged: (val) {
                                  setState(() {
                                    _isLoginMode = val.first;
                                    _errorMessage = '';
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => setState(() {
                                    _useGoogleMethod = true;
                                    _errorMessage = '';
                                  }),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: _useGoogleMethod
                                          ? const Color(0x33D946EF)
                                          : const Color(0xFF1F2937),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: _useGoogleMethod
                                            ? const Color(0xFFD946EF)
                                            : Colors.white12,
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Colors.white,
                                          child: Text(
                                            'G',
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Google / Gmail',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                              Text(
                                                'Satu klik OAuth Google',
                                                style: TextStyle(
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
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: () => setState(() {
                                    _useGoogleMethod = false;
                                    _errorMessage = '';
                                  }),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: !_useGoogleMethod
                                          ? const Color(0x336366F1)
                                          : const Color(0xFF1F2937),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: !_useGoogleMethod
                                            ? const Color(0xFF6366F1)
                                            : Colors.white12,
                                      ),
                                    ),
                                    child: const Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Color(0xFF4F46E5),
                                          child: Icon(
                                            Icons.smartphone,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Nomor Handphone',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                              Text(
                                                'Verifikasi Kode OTP',
                                                style: TextStyle(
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
                                ),
                              ),
                            ],
                          ),
                          if (_errorMessage.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.redAccent.withOpacity(0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.redAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage,
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 12,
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
                              decoration: InputDecoration(
                                labelText: 'Nama Lengkap Member',
                                hintText: 'Contoh: Nadia Putri',
                                prefixIcon: const Icon(Icons.person_outline),
                                filled: true,
                                fillColor: const Color(0xFF1F2937),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (_useGoogleMethod) ...[
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _showGoogleAccountPickerModal,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const CircleAvatar(
                                  radius: 11,
                                  backgroundColor: Colors.black,
                                  child: Text(
                                    'G',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                label: Text(
                                  _isLoginMode
                                      ? 'Pilih Akun Google (Simulasi OAuth)'
                                      : 'Daftar Cepat dengan Akun Google',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: 'Atau Ketik Alamat Gmail Manual',
                                hintText: 'nama.anda@gmail.com',
                                prefixIcon: const Icon(Icons.mail_outline),
                                filled: true,
                                fillColor: const Color(0xFF1F2937),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _handleManualGoogleSubmit,
                                style: FilledButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.login),
                                label: Text(
                                  _isLoginMode
                                      ? 'Masuk dengan Gmail'
                                      : 'Daftar dengan Gmail',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              decoration: InputDecoration(
                                labelText: 'Nomor Handphone Aktif (+62)',
                                hintText: '0812-8899-4421',
                                prefixIcon: const Icon(Icons.phone_android),
                                filled: true,
                                fillColor: const Color(0xFF1F2937),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (_otpSent) ...[
                              TextField(
                                controller: _otpController,
                                maxLength: 6,
                                decoration: InputDecoration(
                                  labelText:
                                      'Kode OTP Verifikasi (Simulasi: 8492)',
                                  prefixIcon: const Icon(Icons.lock_clock),
                                  filled: true,
                                  fillColor: const Color(0xFF1E1B4B),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: _handlePhoneSubmit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF4F46E5),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.sms_outlined),
                                label: Text(
                                  !_otpSent
                                      ? 'Kirim Kode OTP Verifikasi'
                                      : 'Verifikasi OTP & Masuk Studio',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}