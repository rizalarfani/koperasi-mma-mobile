/// Body `POST /pengajuan-tarik-simpanan` (JSON).
class PengajuanTarikDto {
  const PengajuanTarikDto({
    required this.jenisUuid,
    required this.nominal,
    required this.pin,
  });

  final String jenisUuid;

  /// Nominal yang diterima anggota; biaya admin dipotong terpisah dari saldo.
  final int nominal;

  /// PIN transaksi 6 digit. Jangan di-log atau disimpan.
  final String pin;

  Map<String, dynamic> toJson() => {
    'jenis_simpanan_uuid': jenisUuid,
    'nominal_tarik': nominal,
    'pin': pin,
  };
}
