import '../../../core/utils/json_utils.dart';
import '../dto/simulasi_pembiayaan_dto.dart';

/// Hasil `POST /pembiayaan/simulasi`: angka resmi dari server, disimpan
/// bersama [input] agar yang diajukan persis yang disimulasikan.
class SimulasiPembiayaan {
  const SimulasiPembiayaan({
    required this.input,
    required this.nilaiPembiayaan,
    required this.angsuranPerBulan,
    this.persenMargin,
    this.nominalMargin,
    this.hargaJualKoperasi,
  });

  final SimulasiPembiayaanDto input;
  final double nilaiPembiayaan;
  final double angsuranPerBulan;
  final double? persenMargin;
  final double? nominalMargin;
  final double? hargaJualKoperasi;

  /// `null` bila angka inti tidak dikirim server.
  static SimulasiPembiayaan? tryParse(
    SimulasiPembiayaanDto input,
    Map<String, dynamic> json,
  ) {
    final nilai = asDouble(json['nilai_pembiayaan']);
    final angsuran = asDouble(json['angsuran_per_bulan']);
    if (nilai == null || angsuran == null) return null;
    return SimulasiPembiayaan(
      input: input,
      nilaiPembiayaan: nilai,
      angsuranPerBulan: angsuran,
      persenMargin: asDouble(json['persen_margin']),
      nominalMargin: asDouble(json['nominal_margin']),
      hargaJualKoperasi: asDouble(json['harga_jual_koperasi']),
    );
  }
}
