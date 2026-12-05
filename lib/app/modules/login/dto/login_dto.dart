/// Data masuk untuk `AuthService.login` (`POST /auth/login`).
class LoginDto {
  const LoginDto({
    required this.identifier,
    required this.password,
    this.remember = true,
  });

  /// NIPY atau email.
  final String identifier;
  final String password;

  /// Pilihan "Ingat saya". `false` → sesi hanya berlaku sampai app dibuka
  /// lagi. Hanya dipakai di sisi app; tidak dikirim ke server.
  final bool remember;

  Map<String, dynamic> toJson() => {
    'identifier': identifier,
    'password': password,
  };
}
