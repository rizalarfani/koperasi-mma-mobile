import '../../../core/utils/json_utils.dart';

/// Satu transaksi dari `GET /simpanan/riwayat`.
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
class TransaksiSimpanan {
  const TransaksiSimpanan({
    this.uuid,
    this.jenisSimpanan,
    this.namaSimpanan,
    this.jenisTransaksi,
    this.nominal,
    this.metodePembayaran,
    this.status,
    this.createdAt,
    this.updatedAt,
  });

  final String? uuid;

  /// Kategori: `Pokok`, `Wajib`, `Sukarela`.
  final String? jenisSimpanan;
  final String? namaSimpanan;

  /// `Setor` (uang masuk ke simpanan) atau `Tarik` (penarikan).
  final String? jenisTransaksi;
  final double? nominal;
  final String? metodePembayaran;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isSetor => jenisTransaksi?.toLowerCase() == 'setor';
  bool get isTarik => jenisTransaksi?.toLowerCase() == 'tarik';

  /// Hanya transaksi `Berhasil` (atau tanpa status) bernilai uang yang jelas
  /// arahnya (Setor/Tarik) yang layak ditampilkan di Home.
  bool get isDisplayable {
    final s = status?.toLowerCase();
    return nominal != null &&
        (isSetor || isTarik) &&
        (s == null || s == 'berhasil');
  }

  /// Judul di daftar: nama simpanan, lalu kategori, lalu teks umum.
  String get title => namaSimpanan ?? jenisSimpanan ?? 'Simpanan';

  factory TransaksiSimpanan.fromJson(Map<String, dynamic> json) =>
      TransaksiSimpanan(
        uuid: asString(json['uuid']),
        jenisSimpanan: asString(json['jenis_simpanan']),
        namaSimpanan: asString(json['nama_simpanan']),
        jenisTransaksi: asString(json['jenis_transaksi']),
        nominal: asDouble(json['nominal']),
        metodePembayaran: asString(json['metode_pembayaran']),
        status: asString(json['status']),
        createdAt: asDateTime(json['created_at']),
        updatedAt: asDateTime(json['updated_at']),
      );
}
