import '../../../core/utils/json_utils.dart';

/// Satu baris saldo dari `GET /simpanan/saldo` (per kategori simpanan).
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
class SaldoSimpanan {
  const SaldoSimpanan({
    this.uuid,
    this.jenisSimpanan,
    this.namaSimpanan,
    this.saldo,
    this.createdAt,
    this.updatedAt,
  });

  final String? uuid;

  /// Nama kategori: `Pokok`, `Wajib`, `Sukarela`.
  final String? jenisSimpanan;

  /// Nama jenis simpanan (`nama_simpanan`), untuk mencocokkan jenisnya.
  final String? namaSimpanan;
  final double? saldo;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SaldoSimpanan.fromJson(Map<String, dynamic> json) => SaldoSimpanan(
    uuid: asString(json['uuid']),
    jenisSimpanan: asString(json['jenis_simpanan']),
    namaSimpanan: asString(json['nama_simpanan']),
    saldo: asDouble(json['saldo']),
    createdAt: asDateTime(json['created_at']),
    updatedAt: asDateTime(json['updated_at']),
  );
}

/// Saldo gabungan satu kategori untuk ditampilkan di rincian.
class SaldoRow {
  const SaldoRow(this.kategori, this.saldo, {this.createdAt, this.updatedAt});

  final String kategori;
  final double saldo;

  /// Paling awal tercatat dan paling baru diperbarui di antara baris sekategori.
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

/// Ringkasan saldo simpanan anggota: baris per kategori + `meta`.
class SaldoSummary {
  const SaldoSummary({
    this.items = const [],
    this.totalSaldo,
    this.jumlahJenis,
  });

  final List<SaldoSimpanan> items;

  /// `meta.total_saldo` dari server (dipakai sebagai total di kartu Home).
  final double? totalSaldo;
  final int? jumlahJenis;

  /// Kategori yang selalu ditampilkan di rincian, walau belum punya saldo.
  static const standardKategori = ['Pokok', 'Wajib', 'Sukarela'];

  /// Total saldo: `meta.total_saldo`; bila server tidak mengirimnya,
  /// dijumlahkan dari baris.
  double get total =>
      totalSaldo ?? items.fold<double>(0, (sum, e) => sum + (e.saldo ?? 0));

  /// Baris rincian: Pokok, Wajib, Sukarela (0 bila belum ada), lalu kategori
  /// lain dari server. Baris dengan kategori sama dijumlahkan.
  List<SaldoRow> get rows {
    final byKategori = <String, double>{for (final k in standardKategori) k: 0};
    final created = <String, DateTime>{};
    final updated = <String, DateTime>{};
    for (final item in items) {
      final k = item.jenisSimpanan;
      if (k == null) continue;
      byKategori[k] = (byKategori[k] ?? 0) + (item.saldo ?? 0);
      final c = item.createdAt;
      if (c != null && (created[k] == null || c.isBefore(created[k]!))) {
        created[k] = c;
      }
      final u = item.updatedAt;
      if (u != null && (updated[k] == null || u.isAfter(updated[k]!))) {
        updated[k] = u;
      }
    }
    return [
      for (final e in byKategori.entries)
        SaldoRow(
          e.key,
          e.value,
          createdAt: created[e.key],
          updatedAt: updated[e.key],
        ),
    ];
  }

  /// Waktu pembaruan terbaru di antara semua baris (`null` bila tidak ada).
  DateTime? get lastUpdated {
    DateTime? latest;
    for (final item in items) {
      final t = item.updatedAt;
      if (t != null && (latest == null || t.isAfter(latest))) latest = t;
    }
    return latest;
  }

  bool get isEmpty => items.isEmpty && (totalSaldo ?? 0) == 0;

  factory SaldoSummary.fromJson(
    List<Map<String, dynamic>> data,
    Map<String, dynamic>? meta,
  ) => SaldoSummary(
    items: data.map(SaldoSimpanan.fromJson).toList(),
    totalSaldo: asDouble(meta?['total_saldo']),
    jumlahJenis: asInt(meta?['jumlah_jenis']),
  );
}
