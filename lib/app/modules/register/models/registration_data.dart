/// Data registrasi yang dibawa antar langkah
/// (Register → OTP → Password → Profil → Bank → Syarat & Ketentuan).
///
/// [registrationToken] baru ada setelah OTP terverifikasi (langkah 2) dan
/// dipakai oleh langkah 3–6. Hanya disimpan di memori (lewat `Get.arguments`),
/// tidak pernah di-log atau disimpan ke storage.
class RegistrationData {
  final String name;
  final String email;
  final String nipy;
  final String registrationToken;

  const RegistrationData({
    this.name = '',
    this.email = '',
    this.nipy = '',
    this.registrationToken = '',
  });

  /// `false` bila halaman dibuka tanpa melewati verifikasi OTP.
  bool get hasToken => registrationToken.isNotEmpty;

  RegistrationData copyWith({
    String? name,
    String? email,
    String? nipy,
    String? registrationToken,
  }) => RegistrationData(
    name: name ?? this.name,
    email: email ?? this.email,
    nipy: nipy ?? this.nipy,
    registrationToken: registrationToken ?? this.registrationToken,
  );
}
