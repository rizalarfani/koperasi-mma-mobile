import '../../../core/utils/json_utils.dart';

/// Akun yang baru dibuat oleh `POST /auth/register/complete`.
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
/// Status awal selalu "Menunggu Verifikasi" sampai admin memverifikasi.
class RegisteredUser {
  const RegisteredUser({
    this.uuid,
    this.email,
    this.nipy,
    this.statusKeanggotaan,
  });

  final String? uuid;
  final String? email;
  final String? nipy;
  final String? statusKeanggotaan;

  factory RegisteredUser.fromJson(Map<String, dynamic> json) => RegisteredUser(
    uuid: asString(json['uuid']),
    email: asString(json['email']),
    nipy: asString(json['nipy']),
    statusKeanggotaan: asString(json['status_keanggotaan']),
  );
}
