import '../../../core/utils/json_utils.dart';

/// Ringkasan user dari `POST /auth/login` dan `GET /auth/me`.
///
/// Di kedua endpoint ini `role` berupa string (`"Anggota"`, `"Admin"`).
/// (Di `GET /users/me` role berupa objek; ditangani juga agar aman.)
/// Pembacaan JSON aman terhadap `null`/field hilang (lihat `json_utils.dart`).
class AuthUser {
  const AuthUser({
    this.uuid,
    this.nipy,
    this.namaLengkap,
    this.email,
    this.role,
    this.departemen,
    this.noHandphone,
    this.statusKeanggotaan,
  });

  final String? uuid;
  final String? nipy;
  final String? namaLengkap;
  final String? email;
  final String? role;
  final String? departemen;
  final String? noHandphone;
  final String? statusKeanggotaan;

  bool get isActive => statusKeanggotaan == 'Aktif';

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final role = json['role'];
    return AuthUser(
      uuid: asString(json['uuid']),
      nipy: asString(json['nipy']),
      namaLengkap: asString(json['nama_lengkap']),
      email: asString(json['email']),
      role: asString(role is Map ? role['name'] : role),
      departemen: asString(json['departemen']),
      noHandphone: asString(json['no_handphone']),
      statusKeanggotaan: asString(json['status_keanggotaan']),
    );
  }

  Map<String, dynamic> toJson() => {
    'uuid': uuid,
    'nipy': nipy,
    'nama_lengkap': namaLengkap,
    'email': email,
    'role': role,
    'departemen': departemen,
    'no_handphone': noHandphone,
    'status_keanggotaan': statusKeanggotaan,
  };
}
