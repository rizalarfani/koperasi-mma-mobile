import '../../../data/network/api_client.dart';

/// Body `POST /pengajuan-simpanan` (multipart).
class PengajuanSetoranDto {
  const PengajuanSetoranDto({
    required this.jenisUuid,
    required this.nominalPerBulan,
    required this.pin,
    this.keterangan,
    this.dokumen = const [],
  });

  final String jenisUuid;
  final int nominalPerBulan;

  /// PIN transaksi 6 digit. Jangan di-log atau disimpan.
  final String pin;

  /// Opsional.
  final String? keterangan;

  /// Foto pendukung (field `dokumen`), maksimal 5.
  final List<ApiFile> dokumen;

  Map<String, String> toFields() {
    final note = keterangan?.trim();
    return {
      'jenis_simpanan_uuid': jenisUuid,
      'nominal_per_bulan': '$nominalPerBulan',
      'pin': pin,
      if (note != null && note.isNotEmpty) 'keterangan': note,
    };
  }

  List<ApiFile> get files => dokumen;
}
