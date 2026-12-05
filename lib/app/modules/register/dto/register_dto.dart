/// Langkah 1 registrasi: data awal (`POST /auth/register`).
class RegisterDto {
  const RegisterDto({
    required this.nipy,
    required this.namaLengkap,
    required this.email,
  });

  final String nipy;
  final String namaLengkap;
  final String email;

  Map<String, dynamic> toJson() => {
    'nipy': nipy,
    'nama_lengkap': namaLengkap,
    'email': email,
  };
}
