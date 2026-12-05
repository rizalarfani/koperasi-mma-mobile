import '../../../core/utils/json_utils.dart';

/// Status pengajuan pinjaman dari server (`status_pengajuan`).
enum LoanStatus {
  menunggu('Menunggu Persetujuan'),
  diproses('Diproses'),
  disetujui('Disetujui'),
  ditolak('Ditolak'),
  lunas('Lunas'),
  lainnya('Tidak diketahui');

  const LoanStatus(this.label);
  final String label;

  /// Teks ringkas untuk lencana di kartu (muat di layar sempit).
  String get badgeLabel => this == menunggu ? 'Menunggu' : label;

  /// Nilai yang dikirim ke `status_pengajuan` untuk menyaring daftar.
  String get apiValue => label;

  static LoanStatus fromApi(String? value) {
    final v = value?.trim().toLowerCase();
    for (final s in values) {
      if (s != lainnya && s.label.toLowerCase() == v) return s;
    }
    return lainnya;
  }

  /// Pinjaman yang sudah punya jadwal angsuran.
  bool get hasSchedule =>
      this == disetujui || this == diproses || this == lunas;
}

/// Satu baris jadwal angsuran (`angsuran[]` di detail pinjaman).
class LoanInstallment {
  const LoanInstallment({
    this.uuid,
    this.bulanKe,
    this.nominalPokok,
    this.nominalBunga,
    this.totalAngsuran,
    this.tanggalJatuhTempo,
    this.statusPembayaran,
    this.tanggalBayar,
  });

  final String? uuid;
  final int? bulanKe;
  final double? nominalPokok;
  final double? nominalBunga;
  final double? totalAngsuran;
  final DateTime? tanggalJatuhTempo;

  /// Mis. `Lunas`, `Belum Bayar`.
  final String? statusPembayaran;
  final DateTime? tanggalBayar;

  bool get isPaid => statusPembayaran?.trim().toLowerCase() == 'lunas';

  /// Belum lunas dan lewat jatuh tempo pada [now].
  bool isOverdue(DateTime now) {
    final due = tanggalJatuhTempo;
    if (isPaid || due == null) return false;
    // Jatuh tempo berlaku sampai akhir harinya.
    return !now.isBefore(DateTime(due.year, due.month, due.day + 1));
  }

  /// Selisih hari kalender ke jatuh tempo: positif = masih ada hari, 0 = hari
  /// ini, negatif = terlambat. `null` bila tanpa tanggal jatuh tempo.
  int? daysUntilDue(DateTime now) {
    final due = tanggalJatuhTempo;
    if (due == null) return null;
    final d = DateTime.utc(due.year, due.month, due.day);
    final n = DateTime.utc(now.year, now.month, now.day);
    return d.difference(n).inDays;
  }

  factory LoanInstallment.fromJson(Map<String, dynamic> json) =>
      LoanInstallment(
        uuid: asString(json['uuid']),
        bulanKe: asInt(json['bulan_ke']),
        nominalPokok: asDouble(json['nominal_pokok']),
        nominalBunga: asDouble(json['nominal_bunga']),
        totalAngsuran: asDouble(json['total_angsuran']),
        tanggalJatuhTempo: asDateTime(json['tanggal_jatuh_tempo']),
        statusPembayaran: asString(json['status_pembayaran']),
        tanggalBayar: asDateTime(json['tanggal_bayar']),
      );
}

/// Berkas pendukung pengajuan (`dokumen_pendukung[]`).
class LoanDocument {
  const LoanDocument({this.namaFile, this.url, this.mimetype, this.size});

  final String? namaFile;
  final String? url;
  final String? mimetype;

  /// Ukuran dalam byte.
  final int? size;

  /// `1536` → `1,5 KB`. `null` → `-`.
  String get sizeLabel {
    final s = size;
    if (s == null) return '-';
    if (s < 1024) return '$s B';
    final kb = s / 1024;
    if (kb < 1024) return '${_one(kb)} KB';
    return '${_one(kb / 1024)} MB';
  }

  static String _one(double v) => v.toStringAsFixed(1).replaceAll('.', ',');

  factory LoanDocument.fromJson(Map<String, dynamic> json) => LoanDocument(
    namaFile: asString(json['nama_file']),
    url: asString(json['url']),
    mimetype: asString(json['mimetype']),
    size: asInt(json['size']),
  );
}

/// Ringkasan produk di dalam pengajuan.
class LoanRecordProduct {
  const LoanRecordProduct({
    this.uuid,
    this.namaProduk,
    this.tipeBunga,
    this.sukuBungaTahunan,
    this.persenBiayaAdmin,
  });

  final String? uuid;
  final String? namaProduk;
  final String? tipeBunga;
  final double? sukuBungaTahunan;
  final double? persenBiayaAdmin;

  factory LoanRecordProduct.fromJson(Map<String, dynamic> json) =>
      LoanRecordProduct(
        uuid: asString(json['uuid']),
        namaProduk: asString(json['nama_produk']),
        tipeBunga: asString(json['tipe_bunga']),
        sukuBungaTahunan: asDouble(json['suku_bunga_tahunan']),
        persenBiayaAdmin: asDouble(json['persen_biaya_admin']),
      );
}

/// Satu pengajuan pinjaman dari `GET /pinjaman/riwayat` (daftar) atau
/// `GET /pinjaman/riwayat/{uuid}` (detail, memuat [angsuran]).
///
/// Semua field boleh `null` (pembacaan JSON aman, lihat `json_utils.dart`).
class LoanRecord {
  const LoanRecord({
    this.uuid,
    this.kategoriPengajuan,
    this.nominalPinjaman,
    this.tenorBulan,
    this.biayaAdmin,
    this.danaDiterima,
    this.angsuranPerBulan,
    this.tujuanPinjaman,
    this.statusPengajuan,
    this.keteranganApproval,
    this.dokumen = const [],
    this.tanggalPengajuan,
    this.createdAt,
    this.updatedAt,
    this.produk,
    this.angsuran = const [],
  });

  final String? uuid;
  final String? kategoriPengajuan;
  final double? nominalPinjaman;
  final int? tenorBulan;
  final double? biayaAdmin;
  final double? danaDiterima;
  final double? angsuranPerBulan;
  final String? tujuanPinjaman;
  final String? statusPengajuan;
  final String? keteranganApproval;
  final List<LoanDocument> dokumen;
  final DateTime? tanggalPengajuan;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final LoanRecordProduct? produk;

  /// Kosong pada respons daftar; terisi pada detail pinjaman yang disetujui.
  final List<LoanInstallment> angsuran;

  LoanStatus get status => LoanStatus.fromApi(statusPengajuan);

  String get title => produk?.namaProduk ?? 'Pinjaman';

  /// Tanggal tampil: tanggal pengajuan, lalu `created_at`.
  DateTime? get submittedAt => tanggalPengajuan ?? createdAt;

  /// Total yang dibayar sampai lunas: angsuran × tenor (`null` bila salah satu
  /// tidak ada).
  double? get totalBayar => (angsuranPerBulan == null || tenorBulan == null)
      ? null
      : angsuranPerBulan! * tenorBulan!;

  int get paidCount => angsuran.where((a) => a.isPaid).length;

  /// Jumlah angsuran menurut jadwal; bila jadwal kosong, jatuh ke tenor.
  int get installmentCount =>
      angsuran.isNotEmpty ? angsuran.length : (tenorBulan ?? 0);

  /// 0..1; 0 bila belum ada jadwal.
  double get progress =>
      angsuran.isEmpty ? 0 : (paidCount / angsuran.length).clamp(0, 1);

  /// Total angsuran yang belum lunas.
  double get remaining => angsuran
      .where((a) => !a.isPaid)
      .fold<double>(0, (sum, a) => sum + (a.totalAngsuran ?? 0));

  /// Angsuran belum lunas dengan jatuh tempo terdekat.
  LoanInstallment? get nextInstallment {
    final unpaid = angsuran.where((a) => !a.isPaid).toList()
      ..sort(
        (a, b) => (a.tanggalJatuhTempo ?? DateTime(9999)).compareTo(
          b.tanggalJatuhTempo ?? DateTime(9999),
        ),
      );
    return unpaid.isEmpty ? null : unpaid.first;
  }

  factory LoanRecord.fromJson(Map<String, dynamic> json) => LoanRecord(
    uuid: asString(json['uuid']),
    kategoriPengajuan: asString(json['kategori_pengajuan']),
    nominalPinjaman: asDouble(json['nominal_pinjaman']),
    tenorBulan: asInt(json['tenor_bulan']),
    biayaAdmin: asDouble(json['biaya_admin']),
    danaDiterima: asDouble(json['dana_diterima']),
    angsuranPerBulan: asDouble(json['angsuran_per_bulan']),
    tujuanPinjaman: asString(json['tujuan_pinjaman']),
    statusPengajuan: asString(json['status_pengajuan']),
    keteranganApproval: asString(json['keterangan_approval']),
    dokumen: asMapList(
      json['dokumen_pendukung'],
    ).map(LoanDocument.fromJson).toList(),
    tanggalPengajuan: asDateTime(json['tanggal_pengajuan']),
    createdAt: asDateTime(json['created_at']),
    updatedAt: asDateTime(json['updated_at']),
    produk: asMap(json['produk_pinjaman']) == null
        ? null
        : LoanRecordProduct.fromJson(asMap(json['produk_pinjaman'])!),
    angsuran:
        (asMapList(json['angsuran']).map(LoanInstallment.fromJson).toList()
          ..sort((a, b) => (a.bulanKe ?? 0).compareTo(b.bulanKe ?? 0))),
  );
}
