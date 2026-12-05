import '../../../core/utils/json_utils.dart';

/// Kartu anggota digital dari `GET /users/kartu-anggota`.
class MemberCard {
  const MemberCard({
    this.nomorAnggota,
    this.namaLengkap,
    this.statusKeanggotaan,
    this.qrCodeData,
    this.koperasiNama,
    this.departemen,
    this.tanggalBergabung,
    this.fotoProfil,
    this.fotoProfilUrl,
    this.koperasiLegalitas,
  });

  final String? nomorAnggota;
  final String? namaLengkap;
  final String? statusKeanggotaan;

  /// Isi QR (base64 dari JSON) persis seperti dari server.
  final String? qrCodeData;
  final String? koperasiNama;
  final String? departemen;
  final DateTime? tanggalBergabung;
  final String? fotoProfil;

  /// URL bertanda tangan untuk [fotoProfil] (berlaku 10 menit).
  final String? fotoProfilUrl;
  final String? koperasiLegalitas;

  bool get isActive => statusKeanggotaan == 'Aktif';

  factory MemberCard.fromJson(Map<String, dynamic> json) {
    final info = asMap(json['koperasi_info']);
    return MemberCard(
      nomorAnggota: asString(json['nomor_anggota']),
      namaLengkap: asString(json['nama_lengkap']),
      statusKeanggotaan: asString(json['status_keanggotaan']),
      qrCodeData: asString(json['qr_code_data']),
      koperasiNama: asString(info?['nama']),
      koperasiLegalitas: asString(info?['legalitas']),
      departemen: asString(json['departemen']),
      // Format server: "2026-09-27 19:00:52"
      tanggalBergabung: asDateTime(json['tanggal_bergabung']),
      fotoProfil: asString(json['foto_profil']),
      fotoProfilUrl: asString(json['foto_profil_url']),
    );
  }
}
