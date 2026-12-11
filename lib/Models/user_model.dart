/// Status autentikasi untuk mengatur alur layar Login -> Transisi -> Studio
enum AuthStatus {
  unauthenticated,
  transitioningIn,
  authenticated,
  transitioningOut,
}

/// Model Data Pengguna (Akun Google Gmail atau Nomor Handphone OTP)
class UserProfile {
  final String name;
  final String
  method; // 'Google Account (Gmail)' atau 'Nomor Handphone (OTP SMS)'
  final String identifier; // Alamat email atau nomor telepon
  final String phoneBackup;
  final String avatarInitials;
  final String tier;
  final String joinDate;

  const UserProfile({
    required this.name,
    required this.method,
    required this.identifier,
    required this.phoneBackup,
    required this.avatarInitials,
    required this.tier,
    required this.joinDate,
  });

  UserProfile copyWith({
    String? name,
    String? method,
    String? identifier,
    String? phoneBackup,
    String? avatarInitials,
    String? tier,
    String? joinDate,
  }) {
    return UserProfile(
      name: name ?? this.name,
      method: method ?? this.method,
      identifier: identifier ?? this.identifier,
      phoneBackup: phoneBackup ?? this.phoneBackup,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      tier: tier ?? this.tier,
      joinDate: joinDate ?? this.joinDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'method': method,
    'identifier': identifier,
    'phoneBackup': phoneBackup,
    'avatarInitials': avatarInitials,
    'tier': tier,
    'joinDate': joinDate,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String? ?? 'Member Baroedak',
      method: json['method'] as String? ?? 'Google Account (Gmail)',
      identifier: json['identifier'] as String? ?? '',
      phoneBackup: json['phoneBackup'] as String? ?? '',
      avatarInitials: json['avatarInitials'] as String? ?? 'MB',
      tier: json['tier'] as String? ?? 'Member Reguler',
      joinDate: json['joinDate'] as String? ?? '10 Nov 2026',
    );
  }
}
