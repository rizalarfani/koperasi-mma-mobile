import '../../../core/utils/json_utils.dart';

/// Profil lengkap dari `GET /users/me` (dan hasil `PATCH /users/me`).
///
/// Di endpoint ini `role` berupa objek `{uuid, name, description}`.
/// Hampir semua field bisa `null` (belum diisi anggota).
class UserProfile {
  const UserProfile({
    this.uuid,
    this.nipy,
    this.namaLengkap,
    this.email,
    this.roleName,
    this.statusKeanggotaan,
    this.tempatLahir,
    this.tanggalLahir,
    this.jenisKelamin,
    this.agama,
    this.alamat,
    this.kodePos,
    this.departemen,
    this.jabatan,
    this.noHandphone,
    this.noRekening,
    this.namaBank,
    this.fotoProfil,
    this.fotoProfilUrl,
    this.fotoKtp,
    this.fotoSelfie,
  });

  final String? uuid;
  final String? nipy;
  final String? namaLengkap;
  final String? email;
  final String? roleName;
  final String? statusKeanggotaan;
  final String? tempatLahir;
  final String? tanggalLahir;
  final String? jenisKelamin;
  final String? agama;
  final String? alamat;
  final String? kodePos;
  final String? departemen;
  final String? jabatan;
  final String? noHandphone;
  final String? noRekening;
  final String? namaBank;

  /// Path berkas di server (mis. `storage/kyc/foto_profil-...jpg`). Folder
  /// `storage/` hanya bisa dibuka lewat URL bertanda tangan.
  final String? fotoProfil;

  /// URL bertanda tangan untuk [fotoProfil], berlaku 10 menit.
  final String? fotoProfilUrl;

  /// Sumber gambar foto profil untuk ditampilkan.
  String? get photo => fotoProfilUrl ?? fotoProfil;
  final String? fotoKtp;
  final String? fotoSelfie;

  /// Anggota yang sudah diverifikasi (badge centang di Home/Profil).
  bool get isVerified => statusKeanggotaan == 'Aktif';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    String? str(String key) => asString(json[key]);

    final role = json['role'];
    return UserProfile(
      uuid: str('uuid'),
      nipy: str('nipy'),
      namaLengkap: str('nama_lengkap'),
      email: str('email'),
      roleName: asString(role is Map ? role['name'] : role),
      statusKeanggotaan: str('status_keanggotaan'),
      tempatLahir: str('tempat_lahir'),
      tanggalLahir: str('tanggal_lahir'),
      jenisKelamin: str('jenis_kelamin'),
      agama: str('agama'),
      alamat: str('alamat'),
      kodePos: str('kode_pos'),
      departemen: str('departemen'),
      jabatan: str('jabatan'),
      noHandphone: str('no_handphone'),
      noRekening: str('no_rekening'),
      namaBank: str('nama_bank'),
      fotoProfil: str('foto_profil'),
      fotoProfilUrl: str('foto_profil_url'),
      fotoKtp: str('foto_ktp'),
      fotoSelfie: str('foto_selfie'),
    );
  }
}
