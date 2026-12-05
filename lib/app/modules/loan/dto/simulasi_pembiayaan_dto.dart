/// Body `POST /pembiayaan/simulasi`.
///
/// `persen_margin` sengaja tidak dikirim: server memakai margin bawaan yang
/// sama dengan yang dipakai saat pengajuan.
class SimulasiPembiayaanDto {
  const SimulasiPembiayaanDto({
    required this.hargaBarang,
    required this.uangMuka,
    required this.tenorBulan,
  });

  final int hargaBarang;
  final int uangMuka;
  final int tenorBulan;

  /// Batas server untuk pengajuan anggota.
  static const maxTenor = 10;

  Map<String, dynamic> toJson() => {
    'harga_asli_barang': hargaBarang,
    'uang_muka': uangMuka,
    'tenor_bulan': tenorBulan,
  };
}
