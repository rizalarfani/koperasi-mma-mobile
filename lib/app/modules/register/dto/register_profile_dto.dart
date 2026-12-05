/// Langkah 4 registrasi: profil (`POST /auth/register/profile`).
class RegisterProfileDto {
  const RegisterProfileDto({
    required this.registrationToken,
    required this.namaLengkap,
    required this.nik,
    required this.jenisKelamin,
    required this.departemen,
    required this.alamat,
  });

  final String registrationToken;
  final String namaLengkap;

  /// 16 digit angka (unik).
  final String nik;

  /// `Laki-laki` atau `Perempuan`.
  final String jenisKelamin;
  final String departemen;
  final String alamat;

  Map<String, dynamic> toJson() => {
    'registration_token': registrationToken,
    'nama_lengkap': namaLengkap,
    'nik': nik,
    'jenis_kelamin': jenisKelamin,
    'departemen': departemen,
    'alamat': alamat,
  };
}
