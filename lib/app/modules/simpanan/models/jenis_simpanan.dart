import '../../../core/utils/json_utils.dart';

/// Satu jenis simpanan dari `GET /jenis-simpanan`.
class JenisSimpanan {
  const JenisSimpanan({
    this.uuid,
    this.nama,
    this.kategori,
    this.bisaDitarikKapanSaja,
    this.aturanBulanTarik,
    this.isActive,
  });

  final String? uuid;
  final String? nama;

  /// `Pokok`, `Wajib`, `Sukarela`, atau `Khusus`.
  final String? kategori;
  final bool? bisaDitarikKapanSaja;

  /// Nomor bulan dipisah koma (mis. `"1,6,12"`), dipakai bila tidak bisa
  /// ditarik kapan saja.
  final String? aturanBulanTarik;
  final bool? isActive;

  /// Anggota hanya mengajukan setoran/penarikan untuk Sukarela dan Khusus;
  /// Pokok dan Wajib diatur koperasi.
  bool get isMemberSelectable => kategori == 'Sukarela' || kategori == 'Khusus';

  /// Nama tampil. Kategori ditambahkan bila belum tersebut di nama, sehingga
  /// dua jenis bernama sama di kategori berbeda tetap bisa dibedakan.
  String get label {
    final n = nama;
    final k = kategori;
    if (n == null) return k ?? 'Simpanan';
    if (k == null || n.toLowerCase().contains(k.toLowerCase())) return n;
    return '$n ($k)';
  }

  List<int> get bulanTarik => [
    for (final part in (aturanBulanTarik ?? '').split(','))
      if ((int.tryParse(part.trim()) ?? 0) case final m when m >= 1 && m <= 12)
        m,
  ];

  /// Aturan server: bebas ditarik, atau hanya pada bulan di [bulanTarik].
  /// Tanpa keterangan dari server dianggap bebas (server tetap memeriksa).
  bool canWithdrawIn(int month) =>
      bisaDitarikKapanSaja != false || bulanTarik.contains(month);

  static const _bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Nama bulan (1–12) dalam bahasa Indonesia; di luar itu `-`.
  static String namaBulan(int month) =>
      month >= 1 && month <= 12 ? _bulan[month - 1] : '-';

  /// Penjelasan batasan penarikan; `null` bila bebas.
  String? get withdrawRule {
    if (bisaDitarikKapanSaja != false) return null;
    final months = bulanTarik;
    if (months.isEmpty) return 'Belum ada jadwal penarikan untuk simpanan ini.';
    return 'Hanya bisa ditarik pada bulan '
        '${months.map((m) => _bulan[m - 1]).join(', ')}.';
  }

  factory JenisSimpanan.fromJson(Map<String, dynamic> json) => JenisSimpanan(
    uuid: asString(json['uuid']),
    nama: asString(json['nama']),
    kategori: asString(json['kategori']),
    bisaDitarikKapanSaja: asBool(json['bisa_ditarik_kapan_saja']),
    aturanBulanTarik: asString(json['aturan_bulan_tarik']),
    isActive: asBool(json['is_active']),
  );
}
