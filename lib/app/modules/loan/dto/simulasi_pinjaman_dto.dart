/// Body `POST /pinjaman/simulasi`.
class SimulasiPinjamanDto {
  const SimulasiPinjamanDto({
    required this.produkUuid,
    required this.nominal,
    required this.tenorBulan,
  });

  final String produkUuid;
  final int nominal;
  final int tenorBulan;

  Map<String, dynamic> toJson() => {
    'produk_pinjaman_uuid': produkUuid,
    'nominal_pinjaman': nominal,
    'tenor_bulan': tenorBulan,
  };
}
