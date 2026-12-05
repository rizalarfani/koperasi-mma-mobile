import '../../../data/network/api_client.dart';
import 'simulasi_pembiayaan_dto.dart';

/// Body `POST /pembiayaan/pengajuan` (multipart).
///
/// `biaya_administrasi`, `adm_pickup`, dan `persen_margin` tidak pernah
/// dikirim: nilainya urusan koperasi, bukan pemohon.
class PengajuanPembiayaanDto {
  const PengajuanPembiayaanDto({
    required this.simulasi,
    required this.jenisBarang,
    required this.merk,
    required this.tipeModel,
    required this.pin,
    this.namaDealer,
    this.namaPenjual,
    this.dokumen = const [],
  });

  final SimulasiPembiayaanDto simulasi;
  final String jenisBarang;
  final String merk;
  final String tipeModel;

  /// PIN transaksi 6 digit. Jangan di-log atau disimpan.
  final String pin;

  /// Opsional.
  final String? namaDealer;
  final String? namaPenjual;

  /// Foto pendukung (field `dokumen`), maksimal 5.
  final List<ApiFile> dokumen;

  /// Batas panjang teks di server.
  static const maxTextLength = 100;

  /// Angsuran anggota dibayar lewat potong gaji.
  static const caraBayar = 'Potong Gaji';

  Map<String, String> toFields() {
    final dealer = namaDealer?.trim();
    final seller = namaPenjual?.trim();
    return {
      'jenis_barang': jenisBarang.trim(),
      'merk': merk.trim(),
      'tipe_model': tipeModel.trim(),
      'harga_asli_barang': '${simulasi.hargaBarang}',
      'uang_muka': '${simulasi.uangMuka}',
      'tenor_bulan': '${simulasi.tenorBulan}',
      'cara_bayar': caraBayar,
      'pin': pin,
      if (dealer != null && dealer.isNotEmpty) 'nama_dealer': dealer,
      if (seller != null && seller.isNotEmpty) 'nama_penjual': seller,
    };
  }

  List<ApiFile> get files => dokumen;
}
