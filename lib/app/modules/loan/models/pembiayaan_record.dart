import '../../../core/utils/json_utils.dart';
import 'loan_record.dart';

/// Rincian barang pada pembiayaan (`detail_barang`).
class DetailBarang {
  const DetailBarang({
    this.namaDealer,
    this.namaPenjual,
    this.jenisBarang,
    this.merk,
    this.tipeModel,
    this.hargaAsli,
    this.persenMargin,
    this.nominalMargin,
    this.hargaJualKoperasi,
    this.uangMuka,
    this.nilaiPembiayaan,
    this.biayaAdministrasi,
    this.admPickup,
    this.caraBayar,
  });

  final String? namaDealer;
  final String? namaPenjual;
  final String? jenisBarang;
  final String? merk;
  final String? tipeModel;
  final double? hargaAsli;
  final double? persenMargin;
  final double? nominalMargin;
  final double? hargaJualKoperasi;
  final double? uangMuka;
  final double? nilaiPembiayaan;
  final double? biayaAdministrasi;
  final double? admPickup;
  final String? caraBayar;

  factory DetailBarang.fromJson(Map<String, dynamic> json) => DetailBarang(
    namaDealer: asString(json['nama_dealer']),
    namaPenjual: asString(json['nama_penjual']),
    jenisBarang: asString(json['jenis_barang']),
    merk: asString(json['merk']),
    tipeModel: asString(json['tipe_model']),
    hargaAsli: asDouble(json['harga_asli_barang']),
    persenMargin: asDouble(json['persen_margin']),
    nominalMargin: asDouble(json['nominal_margin']),
    hargaJualKoperasi: asDouble(json['harga_jual_koperasi']),
    uangMuka: asDouble(json['uang_muka']),
    nilaiPembiayaan: asDouble(json['nilai_pembiayaan']),
    biayaAdministrasi: asDouble(json['biaya_administrasi']),
    admPickup: asDouble(json['adm_pickup']),
    caraBayar: asString(json['cara_bayar']),
  );
}

/// Satu pengajuan kredit barang (`/pembiayaan/riwayat[/{uuid}]`).
///
/// Bagian yang sama dengan pinjaman (status, tenor, jadwal angsuran) disimpan
/// sebagai [loan], sehingga hitungan dan pelacak prosesnya dipakai bersama.
/// Bedanya di respons: `nominal_pembiayaan` dan `jadwal_angsuran`.
class PembiayaanRecord {
  const PembiayaanRecord({this.loan = const LoanRecord(), this.barang});

  final LoanRecord loan;
  final DetailBarang? barang;

  String? get uuid => loan.uuid;

  /// Mis. `Samsung Galaxy A56`.
  String get title {
    final name = [barang?.merk, barang?.tipeModel].nonNulls.join(' ');
    return name.isEmpty ? 'Kredit barang' : name;
  }

  String get caraBayar => barang?.caraBayar ?? 'Potong Gaji';

  /// Keterangan pembayaran untuk pelacak proses.
  String get paymentNote => caraBayar == 'Potong Gaji'
      ? 'Dipotong dari gaji'
      : 'Cara bayar: $caraBayar';

  factory PembiayaanRecord.fromJson(Map<String, dynamic> json) {
    final detail = asMap(json['detail_barang']);
    return PembiayaanRecord(
      loan: LoanRecord.fromJson({
        ...json,
        'nominal_pinjaman':
            json['nominal_pembiayaan'] ?? json['nominal_pinjaman'],
        'angsuran': json['jadwal_angsuran'] ?? json['angsuran'],
      }),
      barang: detail == null ? null : DetailBarang.fromJson(detail),
    );
  }
}
