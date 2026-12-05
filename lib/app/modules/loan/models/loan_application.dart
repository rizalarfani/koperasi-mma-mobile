import '../../../core/utils/json_utils.dart';

/// Pengajuan pinjaman yang berhasil dikirim (`POST /pinjaman/pengajuan`).
/// Semua field boleh `null`.
class LoanApplication {
  const LoanApplication({
    this.uuid,
    this.nominalPinjaman,
    this.tenorBulan,
    this.biayaAdmin,
    this.danaDiterima,
    this.angsuranPerBulan,
    this.tujuanPinjaman,
    this.statusPengajuan,
    this.tanggalPengajuan,
  });

  final String? uuid;
  final double? nominalPinjaman;
  final int? tenorBulan;
  final double? biayaAdmin;
  final double? danaDiterima;
  final double? angsuranPerBulan;
  final String? tujuanPinjaman;

  /// Mis. `Menunggu Persetujuan`.
  final String? statusPengajuan;
  final DateTime? tanggalPengajuan;

  factory LoanApplication.fromJson(Map<String, dynamic> json) =>
      LoanApplication(
        uuid: asString(json['uuid']),
        nominalPinjaman: asDouble(json['nominal_pinjaman']),
        tenorBulan: asInt(json['tenor_bulan']),
        biayaAdmin: asDouble(json['biaya_admin']),
        danaDiterima: asDouble(json['dana_diterima']),
        angsuranPerBulan: asDouble(json['angsuran_per_bulan']),
        tujuanPinjaman: asString(json['tujuan_pinjaman']),
        statusPengajuan: asString(json['status_pengajuan']),
        tanggalPengajuan: asDateTime(json['tanggal_pengajuan']),
      );
}
