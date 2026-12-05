/// Langkah 3 registrasi: password dan PIN (`POST /auth/register/password`).
class RegisterPasswordDto {
  const RegisterPasswordDto({
    required this.registrationToken,
    required this.password,
    this.pin,
  });

  final String registrationToken;
  final String password;

  /// 6 digit angka. Opsional di server; dikirim hanya bila diisi.
  final String? pin;

  Map<String, dynamic> toJson() => {
    'registration_token': registrationToken,
    'password': password,
    if (pin != null && pin!.isNotEmpty) 'pin': pin,
  };
}
